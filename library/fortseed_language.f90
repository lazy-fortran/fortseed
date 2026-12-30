! Tests of a language that starts here. Its test program goes through the processors with next_processor and calls test_stage.
!
! Test programs, in tests/ for the compiler and in tests/FIRST/ for stage 1, each of them translated and run on its own:
!   NAME.SUFFIX            has to give NAME.expected, with NAME.input as input if there is one.
!                          NAME.expected comes from the usual compiler of the language
!   rejected_NAME.SUFFIX   has to be rejected with status 1 and a message
!   stopped_NAME.SUFFIX    has to stop with status 2 and a message
module fortseed_language
  use fortseed_tools, only: build, fail, newline, number_text, output_line, output_of, processor, read_file, run, runs, starter, work
  implicit none
  private
  public :: check_first_stage, compare, needs, place, test_folder, test_stage

contains

  ! Where bootstrap.sh finds the files of another repository
  function place(name) result(folder)
    character(len=*), intent(in) :: name
    character(len=:), allocatable :: folder

    folder = output_line('sed -n "s/^'//name//' //p" '//build//'/places')
  end function place

  ! Without a program that a test needs, it says so. In the CI this is an error
  logical function needs(program)
    character(len=*), intent(in) :: program

    needs = runs('command -v '//program//' > /dev/null')
    if (needs) return
    write (*, '(a)') 'NOT compared with '//program//', which is missing'
    if (runs('test -n "$CI"')) stop 1
  end function needs

  ! Stage 1 by gfortran with all checks, because F0 does not know types. It has to translate stage 2 as the one by F0 does
  subroutine check_first_stage(first, sources)
    character(len=*), intent(in) :: first, sources
    character(len=:), allocatable :: program, texts

    if (.not. needs('gfortran')) return
    program = work//'/checked'
    texts = place('fortseed')//'/first_stage.f90 '//place('fortseed')//'/small_language.f90 '//first//'.f90'
    call run('gfortran -std=f2008 -Wall -Wextra -Werror -Wno-integer-division -fcheck=all -fsanitize=undefined '// &
             '-fno-sanitize-recover -J'//work//' -o '//program//' '//texts//' '//place('fortseed')//'/tests/bytes.f90')
    call compare(program, starter//build//'/'//first, sources)
  end subroutine check_first_stage

  ! Two compilers write the same for the same source
  subroutine compare(one, other, sources)
    character(len=*), intent(in) :: one, other, sources

    call run('cat '//sources//' | '//one//' > '//work//'/one')
    call run('cat '//sources//' | '//other//' | cmp - '//work//'/one')
  end subroutine compare

  ! The compiler STAGE translates its own sources to what it was made of, and so does `usual`, the same one by the usual compiler of the
  ! language. FIRST is empty as long as there is no stage 1
  subroutine test_stage(first, stage, sources, suffix, usual)
    character(len=*), intent(in) :: first, stage, sources, suffix, usual

    call run('cat '//sources//' | '//starter//build//'/'//stage//' | cmp - '//build//'/'//stage//'.a2')
    if (usual /= '') call run('cat '//sources//' | '//usual//' | cmp - '//build//'/'//stage//'.a2')
    call test_folder('tests/', stage, suffix)
    if (first == '') return
    call check_first_stage(first, sources)
    call test_folder('tests/'//first//'/', first, suffix)
  end subroutine test_stage

  subroutine test_folder(folder, compiler, suffix)
    character(len=*), intent(in) :: folder, compiler, suffix
    character(len=:), allocatable :: names
    integer :: count, length

    names = output_of('ls '//folder//'*.'//suffix)
    count = 0
    do while (len(names) > 0)
      length = index(names, newline)
      call test(names(:length - 1), names(len(folder) + 1:length - 1), compiler, suffix)
      names = names(length + 1:)
      count = count + 1
    end do
    write (*, '(a)') number_text(count)//' programs passed with '//compiler//' on '//processor
  end subroutine test_folder

  subroutine test(source, name, compiler, suffix)
    character(len=*), intent(in) :: source, name, compiler, suffix
    character(len=:), allocatable :: base, message, output, expected
    integer :: status

    message = output_of(starter//build//'/'//compiler//' < '//source//' 2>&1 > '//work//'/text', status)
    if (index(name, 'rejected_') == 1) then
      if (status /= 1 .or. len(message) == 0) call fail(source//': status '//number_text(status)//' instead of 1', message)
      return
    end if
    if (status /= 0) call fail(source//': status '//number_text(status), message)
    call run('cat '//work//'/text '//place('fortseed')//'/runtime.a2 | '//starter//build//'/a2 > '//work//'/program')
    if (index(name, 'stopped_') == 1) then
      message = output_of('timeout 20 '//starter//work//'/program < /dev/null 2>&1 > /dev/null', status)
      if (status /= 2 .or. len(message) == 0) call fail(source//': status '//number_text(status)//' instead of 2', message)
      return
    end if
    base = source(:len(source) - len(suffix))
    output = output_of('timeout 20 '//starter//work//'/program < '//output_line('ls '//base//'input 2> /dev/null || echo /dev/null'), &
                       status)
    expected = read_file(base//'expected')
    if (len(output) /= len(expected) .or. output /= expected) call fail(source//': other output', output)
    if (status /= 0) call fail(source//': status '//number_text(status))
  end subroutine test
end module fortseed_language
