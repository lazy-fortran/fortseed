! Random programs, translated by F0 and by gfortran, must print the same: random_programs BUILD [SEED [NUMBER]]
module random_text
  use, intrinsic :: iso_fortran_env, only: int64
  use tools, only: newline, number_text
  implicit none
  private
  public :: indented, set_seed, statements

  integer(int64), save :: state = 1
  integer, parameter :: width = 40

contains

  subroutine set_seed(seed)
    integer, intent(in) :: seed

    state = modulo(seed*48271_int64 + 11, 2147483647_int64)
    if (state == 0) state = 1
  end subroutine set_seed

  function between(first, last) result(number)                   ! generator of Park and Miller
    integer, intent(in) :: first, last
    integer :: number

    state = mod(state*48271_int64, 2147483647_int64)
    number = first + int(mod(state/8, int(last - first + 1, int64)))
  end function between

  function one_of(words) result(word)
    character(len=*), intent(in) :: words(:)
    character(len=:), allocatable :: word

    word = trim(words(between(1, size(words))))
  end function one_of

  function letter() result(name)
    character(len=1) :: name

    name = achar(ichar('a') + between(0, 2))
  end function letter

  function relation() result(sign)
    character(len=:), allocatable :: sign

    sign = one_of([character(len=2) :: '==', '/=', '<', '<=', '>', '>='])
  end function relation

  function any_number(first, last) result(text)
    integer, intent(in) :: first, last
    character(len=:), allocatable :: text

    text = number_text(between(first, last))
  end function any_number

  function indented(text) result(moved)
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: moved
    integer :: first, length

    moved = ''
    first = 1
    do while (first <= len(text))
      length = index(text(first:), newline)
      moved = moved//'  '//text(first:first + length - 1)
      first = first + length
    end do
  end function indented

  ! Numbers. Every value stays inside 32 bits.

  function small(e) result(text)
    character(len=*), intent(in) :: e
    character(len=:), allocatable :: text

    text = 'mod('//e//', 1000)'
  end function small

  function bounded(e) result(text)
    character(len=*), intent(in) :: e
    character(len=:), allocatable :: text

    text = 'mod('//e//', 100000)'
  end function bounded

  recursive function number(depth) result(e)
    integer, intent(in) :: depth
    character(len=:), allocatable :: e, p, q
    character(len=width), parameter :: names(6) = [character(len=width) :: 'a', 'b', 'c', 'x(3)', 'x(1 + mod(abs1(a), 7))', &
      'f(b, c)']
    integer :: kind

    if (depth == 0) then
      kind = between(1, 7)
      if (kind <= 6) e = trim(names(min(kind, 6)))
      if (kind == 7) e = any_number(0, 99)
      return
    end if
    p = number(depth - 1)
    q = number(depth - 1)
    select case (between(1, 12))
    case (1)
      e = bounded('('//p//' + '//q//')')
    case (2)
      e = bounded('('//p//' - '//q//')')
    case (3)
      e = small(p)//'*'//small(q)
    case (4)
      e = '(-'//small(p)//')'
    case (5)
      e = small(p)//' - (-'//q//')'
    case (6)
      e = '('//p//')/(abs1('//q//') + 1)'
    case (7)
      e = 'mod('//p//', abs1('//q//') + 1)'
    case (8)
      e = 'iand('//p//', '//q//')'
    case (9)
      e = 'ior('//p//', '//q//')'
    case (10)
      e = 'ieor('//p//', '//q//')'
    case (11)
      e = bounded('ishft('//p//', mod('//q//', 33))')
    case default
      e = 'ichar(achar(iand('//p//', 127)))'
    end select
  end function number

  recursive function condition(depth) result(e)
    integer, intent(in) :: depth
    character(len=:), allocatable :: e, p, q

    if (depth == 0) then
      e = bounded(number(1))//' '//relation()
      e = e//' '//bounded(number(1))
      return
    end if
    p = condition(depth - 1)
    q = condition(depth - 1)
    select case (between(1, 4))
    case (1)
      e = p//' .and. '//q
    case (2)
      e = p//' .or. '//q
    case (3)
      e = '('//p//' .or. '//q//')'
    case default
      e = '.not. ('//p//')'
    end select
  end function condition

  ! Statements, each line with its end

  recursive function statements(depth) result(text)
    integer, intent(in) :: depth
    character(len=:), allocatable :: text
    integer :: i

    text = ''
    do i = 1, between(1, 4)
      text = text//statement(depth)
    end do
  end function statements

  recursive function statement(depth) result(text)
    integer, intent(in) :: depth
    character(len=:), allocatable :: text, target, i

    select case (between(0, merge(6, 2, depth > 0)))
    case (0, 1)
      target = one_of([character(len=width) :: 'a', 'b', 'c', 'x(2)', 'x(1 + mod(abs1('//letter()//'), 7))'])
      text = target//' = '//bounded(number(2))//newline
    case (2)
      text = 'call s('//one_of([character(len=width) :: 'a', 'x(4)'])
      text = text//', '//bounded(number(1))//', ''text'')'//newline
    case (3, 4)
      text = 'if ('//condition(1)//') then'//newline
      text = text//indented(statements(depth - 1))
      text = text//'else if ('//condition(0)//') then'//newline
      text = text//indented(statements(depth - 1))
      text = text//'else'//newline
      text = text//indented(statements(depth - 1))//'end if'//newline
    case default
      i = 'i'//number_text(depth)
      text = 'do '//i//' = '//any_number(-3, 5)
      text = text//', '//any_number(-1, 7)
      text = text//one_of([character(len=width) :: '', ', 2', ', -1'])//newline
      text = text//'  if ('//condition(0)//') '
      text = text//one_of([character(len=width) :: 'cycle', 'exit'])//newline
      text = text//indented(statements(depth - 1))//'  c = c + '//i//newline//'  c = '//bounded('c')//newline//'end do'//newline
    end select
  end function statement

end module random_text

program random_programs
  use random_text, only: set_seed, statements, indented
  use tools, only: argument, begin, build, fail, finish, newline, number_text, output_of, read_file, run, variable, work, write_file
  implicit none
  character(len=:), allocatable :: starter
  integer :: first, number, seed, compared

  call begin()
  starter = variable('RUN', '')//' '
  first = 1
  number = 5
  if (command_argument_count() > 1) first = number_of(argument(2))
  if (command_argument_count() > 2) number = number_of(argument(3))
  compared = 0
  do seed = first, first + number - 1
    call compare()
  end do
  if (compared == 0) call fail('no program was valid')
  write (*, '(a)') 'random programs: '//number_text(compared)//' of '//number_text(number)// &
    ' valid, all as with gfortran'
  call finish()

contains

  function number_of(text) result(number)
    character(len=*), intent(in) :: text
    integer :: number

    read (text, *) number
  end function number_of

  subroutine compare()
    character(len=:), allocatable :: source, output, expected
    integer :: status

    source = work//'/p'//number_text(seed)//'.f90'
    call write_file(source, random_program())
    output = output_of('cd '//work//' && gfortran -O0 -w -fsanitize=undefined -fno-sanitize-recover -fcheck=all -o host '// &
      source// &
      ' "$OLDPWD/tests/bytes.f90" 2>&1', status)
    if (status /= 0) call fail('gfortran does not translate seed '//number_text(seed), output)
    expected = output_of(work//'/host 2> /dev/null', status)
    if (status /= 0) return                                      ! a result outside of 32 bits: not valid
    compared = compared + 1
    output = output_of('exec 2>&1; '//starter//build//'/f0 < '//source//' > '//work// &
      '/text && cat f0_runtime.a2 >> '// &
      work//'/text && '//starter//build//'/a2 < '//work//'/text > '//work//'/program && timeout 20 '//starter//work//'/program', &
        status)
    if (status == 0 .and. output == expected .and. len(output) == len(expected)) return
    call run('cp '//source//' '//build)
    call fail('seed '//number_text(seed)//', '//build//'/p'//number_text(seed)//'.f90', output)
  end subroutine compare

  function random_program() result(text)
    character(len=:), allocatable :: text
    integer :: i

    text = 'program p'//newline
    text = text//part('start')
    text = text//part('values')
    do i = 1, 12
      text = text//broken(indented(statements(2)))//part('show')
    end do
    text = text//part('procedures')
    text = text//'end program p'//newline
  end function random_program

  ! The lines of random_parts.txt behind = NAME
  function part(name) result(text)
    character(len=*), intent(in) :: name
    character(len=:), allocatable :: text
    character(len=:), allocatable, save :: parts
    integer :: first, length

    if (.not. allocated(parts)) parts = newline//read_file('tests/random_parts.txt')//'= '
    first = index(parts, newline//'= '//name//newline) + len(name) + 4
    length = index(parts(first:), newline//'= ')
    text = parts(first:first + length - 1)
  end function part

  function broken(text) result(changed)                          ! gfortran reads 132 columns
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: changed, line
    integer :: first, cut, length

    changed = ''
    first = 1
    do while (first <= len(text))
      length = index(text(first:), newline)
      line = text(first:first + length - 2)
      do while (len(line) > 110)
        cut = index(line(:110), ' ', back=.true.)
        changed = changed//line(:cut)//'&'//newline
        line = '    '//line(cut:)
      end do
      changed = changed//line//newline
      first = first + length
    end do
  end function broken
end program random_programs
