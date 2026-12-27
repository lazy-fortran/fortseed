program p
  implicit none
  integer :: i, a(3)
  character(len=1) :: c
  call s(1, 'b')
contains
  subroutine s(n, t)
    integer, intent(in) :: n
    character(len=*), intent(in) :: t
    n = 1
  end subroutine s
end program p
