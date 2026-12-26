program p
  implicit none
  integer :: i, a(3)
  character(len=1) :: c
  call f(1)
contains
  function f(n) result(r)
    integer, intent(in) :: n
    integer :: r
    r = n
  end function f
end program p
