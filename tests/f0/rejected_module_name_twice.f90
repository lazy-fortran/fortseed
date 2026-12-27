module m
  implicit none
  integer :: i
contains
  subroutine s()
    i = 1
  end subroutine s
end module m
program p
  use m
  implicit none
  integer :: i
  i = 2
end program p
