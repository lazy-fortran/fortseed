program p
  implicit none
  call s('abc', 4)
contains
  subroutine s(text, i)
    character(len=*), intent(in) :: text
    integer, intent(in) :: i
    if (text(i:i) == 'a') stop 1
  end subroutine s
end program p
