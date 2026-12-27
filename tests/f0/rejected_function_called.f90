program p
  implicit none
  integer :: i, a(3)
  call f(1)
contains
  pure function f(n) result(r)
    integer, intent(in) :: n
    integer :: r
    r = n
  end function f
end program p
