! Statements, declarations, texts and modules of F0.
module numbers
  implicit none
  external :: put_byte
  integer, parameter :: size = 5, low = -3, blank = 32
  integer :: total, squares(size)
contains
  recursive subroutine digits(n)
    integer, intent(in) :: n
    if (n > 9) call digits(n/10)
    call put_byte(ichar('0') + mod(n, 10))
  end subroutine digits

  subroutine show(n)
    integer, intent(in) :: n
    call put_byte(blank)
    if (n < 0) then
      call put_byte(ichar('-'))
      call digits(-n)
    else
      call digits(n)
    end if
  end subroutine show
end module numbers

module texts
  use numbers
  implicit none
  integer, parameter :: line_end = 10
contains
  subroutine text(s)
    character(len=*), intent(in) :: s
    integer :: i
    do i = 1, len(s)
      call put_byte(ichar(s(i:i)))
    end do
  end subroutine text

  subroutine backwards(s)
    character(len=*), intent(in) :: s
    integer :: total             ! hides the variable of the module
    do total = len(s), 1, -1
      if (s(total:total) /= 'b') call put_byte(ichar(s(total:total)))
    end do
    call show(len(s))
    call text(s)
  end subroutine backwards
end module texts

program statements
  use texts
  use numbers
  implicit none
  integer :: i, j, k

  do i = 1, size
    squares(i) = i*i
  end do
  do i = size, 1, -1
    call show(squares(i))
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
  do i = 1, 4                    ! exit in loops inside each other
    do j = low, 100
      if (j > i) exit
      do while (double(j) < 2)
        total = total + 1
        exit
      end do
      total = total + 10*j
    end do
  end do
  call show(total)
  do i = 1, 9                    ! exit behind an inner loop leaves the outer one
    do j = 1, 2
      total = total + 1
    end do
    if (i == 3) exit
  end do
  call show(i)
  call show(total)

  k = 0
  do while (k < 100)
    k = k + 7
    if (k == 14) then
      call text('14')
    else if (k > 30 .and. k /= 35) then
      exit
    else if (k == 35) then
      call text('35, not 42')
    else
      call show(k)
    end if
    call text('; ')
  end do
  call line()

  if (k > 0) then
  end if
  if (k < 0) then
    call text('wrong')
  else
    call text('its "right"! ')
  end if
  call text('')
  call backwards('abc')
  i = 5
  call change(i, j, squares(2))
  call show(j)
  call show(squares(2))
  call line()
  if (j == 6) stop 7
  call text('not reached')

contains

  pure function double(n) result(r)
    integer, intent(in) :: n
    integer :: r
    r = n
    if (n == 1) return
    r = 2*n
  end function double

  subroutine change(a, b, c)
    integer, intent(in) :: a
    integer, intent(out) :: b, c
    integer :: local(3)
    local(1) = a
    local(2) = local(1) + 1
    local(3) = -local(2)
    b = local(2)
    c = local(3)
  end subroutine change

  subroutine line()
    call put_byte(line_end)
  end subroutine line
end program statements
