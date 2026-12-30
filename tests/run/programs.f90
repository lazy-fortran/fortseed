! Test programs, each of them translated and run on its own:
!   tests/a1/NAME.a1  tests/a2/NAME.a2  tests/f0/NAME.f90, and tests/ARCH/a2/NAME.a2 for one processor
!   NAME.expected     output of the program, for A1 the translation in the format of the seed. For Fortran it comes from gfortran with all checks
!   NAME.input, NAME.status   input and status of the program, otherwise empty and 0
!   rejected_NAME.*   has to be rejected with status 1, and the offending text shown
!   stopped_NAME.f90  has to stop with status 2 and a message
program programs
  use fortseed_tools, only: build, fail, newline, next_processor, number_text, output_line, output_of, processor, read_file, &
                   run, starter, work
  implicit none
  character(len=:), allocatable :: names
  integer :: count, length

  do while (next_processor())
    names = output_of('ls tests/a1/*.a1 tests/a2/*.a2 tests/f0/*.f90; ls tests/'//processor//'/a2/*.a2 2> /dev/null || true')
    count = 0
    do while (len(names) > 0)
      length = index(names, newline)
      call test(names(:length - 1))
      names = names(length + 1:)
      count = count + 1
    end do
    if (count < 3) call fail('no test programs')
    write (*, '(a)') number_text(count)//' programs passed on '//processor
  end do

contains

  subroutine test(source)
    character(len=*), intent(in) :: source
    character(len=:), allocatable :: suffix, name
    suffix = source(index(source, '.', back=.true.) + 1:)
    name = source(index(source, '/', back=.true.) + 1:)
    if (index(name, 'rejected_') == 1) then
      call reject(source, suffix)
    else if (suffix == 'a1') then
      call run(starter//build//'/a1 < '//source//' > '//work//'/program')
      call run(starter//build//'/seed < tests/a1/'//name(:len(name) - 2)//'expected | cmp - '//work//'/program')
    else
      call translate(source, suffix)
      call execute(source, source(:len(source) - len(suffix)), index(name, 'stopped_') == 1)
    end if
  end subroutine test

  subroutine reject(source, suffix)
    character(len=*), intent(in) :: source, suffix
    character(len=:), allocatable :: message
    integer :: status
    if (suffix == 'f90') then
      ! F0 leaves wrong arguments and unknown procedures to A2, which then misses a name
      message = output_of('{ '//starter//build//'/f0 < '//source//' && '// &
                          'cat f0_runtime.a2 runtime.a2; } 2>&1 > '// &
                          work//'/text && '//starter//build//'/a2 < '//work//'/text 2>&1 > /dev/null', status)
    else
      message = output_of(starter//build//'/'//suffix//' < '//source//' 2>&1 > /dev/null', status)
    end if
    if (status /= 1) call fail(source//': status '//number_text(status)//' instead of 1', message)
    if (len(message) == 0) call fail(source//': no message')
  end subroutine reject

  subroutine translate(source, suffix)
    character(len=*), intent(in) :: source, suffix
    if (suffix == 'f90') then
      call run(starter//build//'/f0 < '//source//' > '//work//'/text')
      call run('cat '//work//'/text f0_runtime.a2 runtime.a2 | '//starter//build//'/a2 > '//work//'/program')
    else
      call run(starter//build//'/a2 < '//source//' > '//work//'/program')
    end if
  end subroutine translate

  subroutine execute(source, base, is_stopped)
    character(len=*), intent(in) :: source, base
    logical, intent(in) :: is_stopped
    character(len=:), allocatable :: input, output, expected
    character(len=10) :: text
    integer :: status, wanted
    if (is_stopped) then
      output = output_of('timeout 20 '//starter//work//'/program < /dev/null 2>&1 > /dev/null', status)
      if (status /= 2 .or. len(output) == 0) call fail(source//': status '//number_text(status)//' instead of 2', output)
      return
    end if
    input = output_line('ls '//base//'input 2> /dev/null || echo /dev/null')
    text = output_of('cat '//base//'status 2> /dev/null || echo 0')
    read (text, *) wanted
    output = output_of('timeout 20 '//starter//work//'/program < '//input, status)
    expected = read_file(base//'expected')
    if (len(output) /= len(expected) .or. output /= expected) call fail(source//': other output', output)
    if (status /= wanted) call fail(source//': status '//number_text(status)//' instead of '//number_text(wanted))
  end subroutine execute
end program programs
