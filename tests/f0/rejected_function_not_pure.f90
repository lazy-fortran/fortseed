program p
  implicit none
  stop 1
contains
  function f(n) result(r)
    integer, intent(in) :: n
    integer :: r
    r = n
  end function f
end program p
