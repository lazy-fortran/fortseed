! Files and processes for the tests of this repository and of the languages. They run on Linux and use its shell.
module fortseed_tools
  use, intrinsic :: iso_c_binding, only: c_int
  use, intrinsic :: iso_fortran_env, only: int64, output_unit
  implicit none
  private
  public :: argument, next_processor, output_line, fail, finish, number_text, output_of, quoted, read_file, run, runs, variable, write_file

  character(len=*), parameter, public :: newline = achar(10)
  character(len=:), allocatable, public, protected :: build, work, starter, processor

  interface
    function getpid() bind(c, name='getpid') result(process)
      import :: c_int
      integer(c_int) :: process
    end function getpid
  end interface

contains

  ! For each processor that this computer has or emulates, or for the one in ARCH: builds the programs with bootstrap.sh and makes the
  ! folder `work`. Or once for the folder with programs that the first word of the command line names, which RUN runs
  function next_processor() result(answer)
    logical :: answer
    integer, save :: number = 0
    character(len=*), parameter :: known(3) = [character(len=7) :: 'x86_64', 'aarch64', 'riscv64']
    if (allocated(work)) call finish()
    answer = command_argument_count() == 0
    if (.not. answer) then
      number = number + 1
      answer = number == 1
      if (.not. answer) return
      build = output_line('realpath '//quoted(argument(1)))
      starter = variable('RUN', '')//' '
    else
      do
        number = number + 1
        answer = number <= size(known)
        if (.not. answer) return
        processor = trim(known(number))
        if (is_usable()) exit
      end do
      call run('sh bootstrap.sh '//processor)
      build = output_line('realpath build/'//processor)
      starter = output_line('cat '//quoted(build//'/run'))//' '
    end if
    work = output_line('mktemp -d '//quoted(build//'/test.XXXXXX'))
  end function next_processor

  function is_usable() result(answer)
    logical :: answer
    integer :: status
    character(len=:), allocatable :: ignored
    if (variable('ARCH', '') /= '') then
      answer = variable('ARCH', '') == processor
    else
      ignored = output_of('test "$(uname -m | sed s/arm64/aarch64/)" = '//processor//' || command -v qemu-'//processor, status)
      answer = status == 0
    end if
  end function is_usable

  subroutine finish()
    call execute_command_line('rm -rf '//quoted(work))
    deallocate (work)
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

  logical function runs(command)
    character(len=*), intent(in) :: command
    integer :: status

    call execute_command_line(command, exitstat=status)
    runs = status == 0
  end function runs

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
end module fortseed_tools
