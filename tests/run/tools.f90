! Files and processes for the tests. They run on Linux and use its shell.
module tools
  use, intrinsic :: iso_c_binding, only: c_int
  use, intrinsic :: iso_fortran_env, only: int64, output_unit
  implicit none
  private
  public :: argument, begin, output_line, fail, finish, number_text, output_of, read_file, run, variable, write_file

  character(len=*), parameter, public :: newline = achar(10)
  character(len=:), allocatable, public, protected :: build, work, starter

  interface
    function getpid() bind(c, name='getpid') result(process)
      import :: c_int
      integer(c_int) :: process
    end function getpid
  end interface

contains

  ! The folder build with the programs, from the first word of the command line, and a new folder work inside. Without it bootstrap.sh
  ! builds them for the processor ARCH. The command to run them is in RUN, or bootstrap.sh has chosen it
  subroutine begin()
    character(len=:), allocatable :: processor
    if (command_argument_count() > 0) then
      build = output_line('realpath '//quoted(argument(1)))
    else
      processor = variable('ARCH', output_line('uname -m | sed s/arm64/aarch64/'))
      call run('sh bootstrap.sh '//processor)
      build = output_line('realpath build/'//processor)
    end if
    starter = variable('RUN', '')//' '
    if (starter == '') starter = output_line('cat '//quoted(build//'/run'))//' '
    work = output_line('mktemp -d '//quoted(build//'/test.XXXXXX'))
  end subroutine begin

  subroutine finish()
    call execute_command_line('rm -rf '//quoted(work))
  end subroutine finish

  function argument(number) result(word)
    integer, intent(in) :: number
    character(len=:), allocatable :: word
    integer :: length

    call get_command_argument(number, length=length)
    allocate (character(len=length) :: word)
    call get_command_argument(number, word)
  end function argument

  function variable(name, otherwise) result(content)
    character(len=*), intent(in) :: name, otherwise
    character(len=:), allocatable :: content
    integer :: length, status

    call get_environment_variable(name, length=length, status=status)
    content = otherwise
    if (status /= 0) return
    deallocate (content)
    allocate (character(len=length) :: content)
    call get_environment_variable(name, content)
  end function variable

  subroutine fail(name, output)
    character(len=*), intent(in) :: name
    character(len=*), intent(in), optional :: output

    write (*, '(a)') 'FAIL: '//name
    if (present(output)) write (*, '(a)') output(max(1, len(output) - 6000):)
    flush (output_unit)
    if (allocated(work)) call finish()
    stop 1
  end subroutine fail

  ! Files

  function read_file(name) result(content)
    character(len=*), intent(in) :: name
    character(len=:), allocatable :: content
    integer(int64) :: length
    integer :: unit, status

    open (newunit=unit, file=name, access='stream', form='unformatted', status='old', action='read', iostat=status)
    if (status /= 0) call fail('no file '//name)
    inquire (unit=unit, size=length)
    allocate (character(len=length) :: content)
    read (unit, iostat=status) content
    if (status /= 0) call fail('cannot read '//name)
    close (unit)
  end function read_file

  subroutine write_file(name, content)
    character(len=*), intent(in) :: name, content
    integer(int64) :: length
    integer :: unit, status

    open (newunit=unit, file=name, access='stream', form='unformatted', status='replace', action='write')
    write (unit, iostat=status) content
    if (status == 0) close (unit, iostat=status)
    inquire (file=name, size=length)
    if (status /= 0 .or. length /= len(content)) call fail('cannot write '//name//' completely')   ! a full disk may give no error
  end subroutine write_file

  ! Processes

  subroutine run(command)
    character(len=*), intent(in) :: command
    integer :: status

    call execute_command_line(command, exitstat=status)
    if (status /= 0) call fail('status '//number_text(status)//' of '//command)
  end subroutine run

  ! What a command writes. Without status it has to end with 0.
  function output_of(command, status) result(output)
    character(len=*), intent(in) :: command
    integer, intent(out), optional :: status
    character(len=:), allocatable :: output, name

    name = '/tmp/fortseed-test'
    if (allocated(work)) name = work//'/output'
    name = name//'.'//number_text(int(getpid()))
    if (present(status)) then
      call execute_command_line('{ '//command//newline//'} > '//quoted(name), exitstat=status)
    else
      call run('{ '//command//newline//'} > '//quoted(name))
    end if
    output = read_file(name)
    call run('rm '//quoted(name))
  end function output_of

  function output_line(command) result(line)
    character(len=*), intent(in) :: command
    character(len=:), allocatable :: line

    line = output_of(command)
    line = line(:len(line) - 1)
  end function output_line

  ! Text

  function quoted(word) result(text)
    character(len=*), intent(in) :: word
    character(len=:), allocatable :: text
    integer :: i

    text = "'"
    do i = 1, len(word)
      if (word(i:i) == "'") then
        text = text//"'\''"
      else
        text = text//word(i:i)
      end if
    end do
    text = text//"'"
  end function quoted

  function number_text(number) result(text)
    integer, intent(in) :: number
    character(len=:), allocatable :: text
    character(len=12) :: buffer

    write (buffer, '(i0)') number
    text = trim(buffer)
  end function number_text
end module tools
