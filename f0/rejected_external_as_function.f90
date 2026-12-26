program p
  implicit none
  external :: get_byte
  integer :: i
  i = get_byte(1)
end program p
