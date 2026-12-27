program p
  implicit none
  integer :: i, a(3)
  call s(1, 2)
contains
  subroutine s(n, t)
    integer, intent(in) :: n
    character(len=*), intent(in) :: t
  end subroutine s
end program p
