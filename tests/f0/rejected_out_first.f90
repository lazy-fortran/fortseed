program p
  implicit none
  integer :: i
  call s(i, 1)
contains
  subroutine s(m, n)
    integer, intent(out) :: m
    integer, intent(in) :: n
    m = n
  end subroutine s
end program p
