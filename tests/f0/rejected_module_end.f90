module m
  implicit none
contains
  subroutine s()
  end subroutine s
end module n
program p
  use m
  implicit none
  call s()
end program p
