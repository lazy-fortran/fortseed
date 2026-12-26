program p
  implicit none
  integer :: i, a(3)
  character(len=1) :: c
  i = s(1)
contains
  subroutine s(n)
    integer, intent(in) :: n
  end subroutine s
end program p
