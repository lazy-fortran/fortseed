program p
  implicit none
  integer :: i, a(3)
  i = s(1)
contains
  subroutine s(n)
    integer, intent(in) :: n
  end subroutine s
end program p
