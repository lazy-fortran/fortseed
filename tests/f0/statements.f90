! Statements and declarations of Small.
program statements
  implicit none
  external :: get_byte, put_byte
  integer, parameter :: size = 5, low = -3
  character(len=1), parameter :: comma = ',', quote = ''''
  integer :: i, j, k, total, squares(size)
  character(len=1) :: letters(size), one

  do i = 1, size
    squares(i) = i*i
    letters(i) = achar(ichar('a') + i - 1)
  end do
  do i = size, 1, -1
    call show(squares(i))
    call put_byte(ichar(letters(i)))
  end do
  call line()

  k = 1
  do i = 3, k                    ! no turn
    call show(99)
  end do
  call show(i)
  do i = 1, 10, 4
    call show(i)
  end do
  call show(i)                   ! behind the last value
  call line()

  total = 0
  do i = 1, 4                    ! cycle and exit in loops inside each other
    if (i == 2) cycle
    do j = low, 100
      if (j < 0) cycle
      if (j > i) exit
      do while (k_of(j) < 2)
        total = total + 1
        exit
      end do
      total = total + 10*j
    end do
  end do
  call show(total)

  k = 0
  do while (k < 100)
    k = k + 7
    if (k == 14) then
      cycle
    else if (k > 30 .and. k /= 35) then
      exit
    else if (k == 35) then
      call text('never reached before 42')
    else
      call show(k)
    end if
    call text(";")
  end do
  call line()

  if (k > 0) then
  end if
  if (k < 0) then
    call text('wrong')
  else
    call text('it''s "right"')
  end if
  call text("""")
  call text('')
  call text('one')
  one = comma
  call character_and_text(one, one, 'abc')
  call character_and_text(quote, letters(k - 38), achar(65))
  i = 5
  call change(i, squares(2), one)
  call show(i)
  call show(squares(2))
  call text(one)
  call line()
  if (i == 6) stop 7
  call text('not reached')

contains

  function k_of(n) result(r)
    integer, intent(in) :: n
    integer :: r
    r = n
    if (n == 1) return
    r = 2*n
  end function k_of

  subroutine character_and_text(a, b, s)
    character(len=1), intent(in) :: a, b
    character(len=*), intent(in) :: s
    integer :: i                 ! hides the variable of the program
    call put_byte(ichar(a))
    call put_byte(ichar(b))
    do i = len(s), 1, -1
      call put_byte(ichar(s(i:i)))
    end do
    call show(len(s))
    call text(s)
  end subroutine character_and_text

  subroutine change(a, b, c)
    integer, intent(inout) :: a
    integer, intent(out) :: b
    character(len=1), intent(inout) :: c
    integer :: local(3)
    local(1) = a
    local(2) = local(1) + 1
    local(3) = -local(2)
    a = local(2)
    b = local(3)
    if (c == comma) c = '.'
  end subroutine change

  subroutine text(s)
    character(len=*), intent(in) :: s
    integer :: i
    do i = 1, len(s)
      call put_byte(ichar(s(i:i)))
    end do
  end subroutine text

  recursive subroutine digits(n)
    integer, intent(in) :: n
    if (n > 9) call digits(n/10)
    call put_byte(ichar('0') + mod(n, 10))
  end subroutine digits

  subroutine show(n)
    integer, intent(in) :: n
    call put_byte(32)
    if (n < 0) then
      call put_byte(ichar('-'))
      call digits(-n)
    else
      call digits(n)
    end if
  end subroutine show

  subroutine line
    call put_byte(10)
  end subroutine line
end program statements
