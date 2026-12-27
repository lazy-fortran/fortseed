program p
  implicit none
  integer :: i, a(3)
  character(len=1) :: c
  call s(1, 'b')
contains
  subroutine s(n, t)
    integer, intent(in) :: n
    character(len=*), intent(in) :: t
    call s(n, t(1:2))
  end subroutine s
end program p
