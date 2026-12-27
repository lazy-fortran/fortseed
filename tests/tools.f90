! Files, processes and checks for the tests. They run on Linux and use its shell, tar and sha256sum.
module tools
  use, intrinsic :: iso_c_binding, only: c_char, c_int, c_null_char, c_null_ptr, c_ptr
  use, intrinsic :: iso_fortran_env, only: int64, output_unit, real64
  implicit none
  private
  public :: argument, begin, check, has, count_text, digest, digest_of_file, ended, fail, finish, hexadecimal, line_of
  public :: now, number_text, output_line, output_of, process_id, quoted, random_bytes, read_file, replaced, run, seconds_text
  public :: start, stop_process, variable, write_file

  integer, parameter :: no_time = 1                              ! option of waitpid
  integer, parameter :: kill_signal = 9
  character(len=*), parameter, public :: newline = achar(10), return_key = achar(13)
  character(len=:), allocatable, public, protected :: build, work

  interface
    function fork() bind(c, name='fork') result(process)
      import :: c_int
      integer(c_int) :: process
    end function fork
    function getpid() bind(c, name='getpid') result(process)
      import :: c_int
      integer(c_int) :: process
    end function getpid
    function execv(path, words) bind(c, name='execv') result(status)
      import :: c_char, c_int, c_ptr
      character(kind=c_char), intent(in) :: path(*)
      type(c_ptr), intent(in) :: words(*)
      integer(c_int) :: status
    end function execv
    subroutine leave(status) bind(c, name='_exit')
      import :: c_int
      integer(c_int), value :: status
    end subroutine leave
    function waitpid(process, status, options) bind(c, name='waitpid') result(changed)
      import :: c_int
      integer(c_int), value :: process, options
      integer(c_int), intent(out) :: status
      integer(c_int) :: changed
    end function waitpid
    function kill(process, signal) bind(c, name='kill') result(status)
      import :: c_int
      integer(c_int), value :: process, signal
      integer(c_int) :: status
    end function kill
    function usleep(microseconds) bind(c, name='usleep') result(status)
      import :: c_int
      integer(c_int), value :: microseconds
      integer(c_int) :: status
    end function usleep
  end interface

contains

  ! The folder build with the programs, from the first word of the command line, and a new folder work inside
  subroutine begin()
    build = output_line('realpath '//quoted(argument(1)))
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

  subroutine check(name, holds, output)
    character(len=*), intent(in) :: name
    logical, intent(in) :: holds
    character(len=*), intent(in), optional :: output

    if (.not. holds) call fail(name, output)
    write (*, '(a)') 'ok: '//name
    flush (output_unit)
  end subroutine check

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

  function random_bytes(length) result(content)
    integer, intent(in) :: length
    character(len=length) :: content
    integer :: unit

    open (newunit=unit, file='/dev/urandom', access='stream', form='unformatted', status='old', action='read')
    read (unit) content
    close (unit)
  end function random_bytes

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

    name = '/tmp/fortos-test'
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

  ! A program next to this one. It ends with this one at the latest. The command has no operators of the shell but redirections.
  function start(command) result(process)
    character(len=*), intent(in) :: command
    integer :: process
    character(len=:, kind=c_char), allocatable, target :: shell, option, text
    type(c_ptr) :: words(4)
    integer(c_int) :: status

    shell = '/bin/sh'//c_null_char
    option = '-c'//c_null_char
    text = 'exec setpriv --pdeathsig KILL '//command//c_null_char
    words = [address(shell), address(option), address(text), c_null_ptr]
    flush (output_unit)
    process = fork()
    if (process < 0) call fail('no new process')
    if (process > 0) return
    status = execv(shell, words)
    call leave(127_c_int)
  end function start

  function address(text) result(place)
    use, intrinsic :: iso_c_binding, only: c_loc
    character(len=*, kind=c_char), intent(in), target :: text
    type(c_ptr) :: place

    place = c_loc(text)
  end function address

  ! Whether a process ends in time. Status is negative for a signal.
  function ended(process, seconds, status) result(over)
    integer, intent(in) :: process
    real(real64), intent(in) :: seconds
    integer, intent(out), optional :: status
    logical :: over
    integer(c_int) :: code, changed
    real(real64) :: last

    last = now() + seconds
    do
      changed = waitpid(process, code, no_time)
      over = changed == process
      if (over .or. now() > last) exit
      changed = usleep(2000_c_int)
    end do
    if (.not. (over .and. present(status))) return
    status = iand(ishft(code, -8), 255)
    if (iand(code, 127) /= 0) status = -iand(code, 127)
  end function ended

  subroutine stop_process(process)
    integer, intent(in) :: process
    integer(c_int) :: status, code

    status = kill(process, kill_signal)
    status = waitpid(process, code, 0)
  end subroutine stop_process

  function process_id() result(process)
    integer :: process

    process = getpid()
  end function process_id

  function now() result(seconds)
    real(real64) :: seconds
    integer(int64) :: ticks, rate

    call system_clock(ticks, rate)
    seconds = real(ticks, real64)/real(rate, real64)
  end function now

  ! Hashes come from another implementation than that of FortOS

  function digest_of_file(name) result(hash)
    character(len=*), intent(in) :: name
    character(len=64) :: hash

    hash = output_of('sha256sum < '//quoted(name))
  end function digest_of_file

  function digest(content) result(hash)
    character(len=*), intent(in) :: content
    character(len=64) :: hash
    character(len=:), allocatable :: name

    name = work//'/content.'//number_text(process_id())
    call write_file(name, content)
    hash = digest_of_file(name)
  end function digest

  ! Text

  function quoted(word) result(text)
    character(len=*), intent(in) :: word
    character(len=:), allocatable :: text

    text = "'"//replaced(word, "'", "'\''")//"'"
  end function quoted

  function replaced(text, old, new) result(changed)
    character(len=*), intent(in) :: text, old, new
    character(len=:), allocatable :: changed
    integer :: first, step

    if (index(text, old) == 0) then
      changed = text
      return
    end if
    allocate (character(len=len(text) + count_text(text, old)*(len(new) - len(old))) :: changed)
    first = 1
    call copy_parts()
  contains
    subroutine copy_parts()
      integer :: place

      place = 1
      do
        step = index(text(first:), old)
        if (step == 0) exit
        changed(place:place + step - 2) = text(first:first + step - 2)
        place = place + step - 1
        changed(place:place + len(new) - 1) = new
        place = place + len(new)
        first = first + step - 1 + len(old)
      end do
      changed(place:) = text(first:)
    end subroutine copy_parts
  end function replaced

  function count_text(text, part) result(number)
    character(len=*), intent(in) :: text, part
    integer :: number, first, step

    number = 0
    first = 1
    do
      step = index(text(first:), part)
      if (step == 0) exit
      number = number + 1
      first = first + step - 1 + len(part)
    end do
  end function count_text

  function has(text, part) result(found)
    character(len=*), intent(in) :: text, part
    logical :: found

    found = index(text, part) > 0
  end function has

  ! The line that starts at first. Afterwards first is the start of the next one, or 0 behind the last one.
  function line_of(text, first) result(line)
    character(len=*), intent(in) :: text
    integer, intent(inout) :: first
    character(len=:), allocatable :: line
    integer :: length

    length = index(text(first:), newline) - 1
    if (length < 0) length = len(text) - first + 1
    line = text(first:first + length - 1)
    first = first + length + 1
    if (first > len(text)) first = 0
  end function line_of

  function hexadecimal(content) result(text)
    character(len=*), intent(in) :: content
    character(len=2*len(content)) :: text
    character(len=*), parameter :: digits = '0123456789abcdef'
    integer :: i, code

    do i = 1, len(content)
      code = ichar(content(i:i))
      text(2*i - 1:2*i - 1) = digits(code/16 + 1:code/16 + 1)
      text(2*i:2*i) = digits(mod(code, 16) + 1:mod(code, 16) + 1)
    end do
  end function hexadecimal

  function number_text(number) result(text)
    integer, intent(in) :: number
    character(len=:), allocatable :: text
    character(len=12) :: buffer

    write (buffer, '(i0)') number
    text = trim(buffer)
  end function number_text

  function seconds_text(seconds) result(text)
    real(real64), intent(in) :: seconds
    character(len=:), allocatable :: text
    character(len=24) :: buffer

    write (buffer, '(f20.2)') seconds
    text = trim(adjustl(buffer))//' s'
  end function seconds_text
end module tools
