program p
  implicit none
  integer :: i
  i = 1
  call s(i)
contains
  subroutine s(n)
    integer, intent(inout) :: n
    n = n + 1
  end subroutine s
end program p
