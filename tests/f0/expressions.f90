! Operators, their order and the functions of Small.
program expressions
  implicit none
  external :: put_byte
  integer :: a, b, i
  integer, parameter :: big = 2147483647

  a = 7
  b = -3
  call show(a + b*2 - a/2)
  call show((a + b)*2 - (a - b))
  call show(-a*b)
  call show(-a + b)
  call show(a/b)
  call show(-a/2)
  call show(mod(a, b))
  call show(mod(-a, 3))
  call show(a - b - 1)
  call show(a*14/3/2)
  call show(a*14/3*3)
  call show(big)
  call show(-big - 1 + 1)
  call show(iand(a, 5) + ior(8, 1) + ieor(a, 2))
  call show(iand(-1, 255))
  call show(ishft(1, 31))
  call show(ishft(-1, -28))
  call show(ishft(-1, 4))
  call show(ishft(a, 32))
  call show(ishft(a, -32))
  call show(ishft(a, 0))
  call show(ishft(1000, b))
  call show(&
    a + &   ! a comment
    1)
  call show(factorial(5) + factorial(3)*factorial(2))
  call show(ackermann(2, 3))
  do i = 1, 64
    call flag(i)
  end do
  call put_byte(10)
  if (.not. a < b .and. (a == 7 .or. b == 7)) call show(1)
  if (.not. (a > b) .or. a /= 7 .and. b == -3) call show(2)
  if (.not. (.not. a >= 7)) call show(3)
  if (achar(a + 90) == 'a') call show(4)
  if ('a' < 'b' .and. 'Z' <= 'Z' .and. 'b' > 'a' .and. 'a' >= 'Z' .and. 'x' /= 'y') call show(5)
  call put_byte(10)
contains
  subroutine flag(i)
    integer, intent(in) :: i
    integer :: x, y, bits
    x = mod(i, 8) - 4
    y = i/8 - 4
    bits = 0
    if (x == y) bits = bits + 1
    if (x /= y) bits = bits + 2
    if (x < y) bits = bits + 4
    if (x <= y) bits = bits + 8
    if (x > y) bits = bits + 16
    if (x >= y) bits = bits + 32
    call put_byte(bits + 60)
  end subroutine flag

  recursive function factorial(n) result(r)
    integer, intent(in) :: n
    integer :: r
    if (n <= 1) then
      r = 1
    else
      r = n*factorial(n - 1)
    end if
  end function factorial

  recursive function ackermann(m, n) result(r)
    integer, intent(in) :: m, n
    integer :: r
    if (m == 0) then
      r = n + 1
      return
    end if
    if (n == 0) then
      r = ackermann(m - 1, 1)
      return
    end if
    r = ackermann(m - 1, ackermann(m, n - 1))
  end function ackermann

  recursive subroutine digits(n)      ! n <= 0, so that the smallest number works, too
    integer, intent(in) :: n
    if (n < -9) call digits(n/10)
    call put_byte(ichar('0') - mod(n, 10))
  end subroutine digits

  subroutine show(n)
    integer, intent(in) :: n
    if (n < 0) then
      call put_byte(ichar('-'))
      call digits(n)
    else
      call digits(-n)
    end if
    call put_byte(32)
  end subroutine show
end program expressions
