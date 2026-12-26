! Input and output of bytes for programs of the chain that gfortran, Flang or LFortran translates.
subroutine get_byte(byte)
  use, intrinsic :: iso_c_binding, only: c_int
  implicit none
  integer, intent(out) :: byte
  interface
    function getchar() bind(c) result(r)
      import :: c_int
      integer(c_int) :: r
    end function getchar
  end interface
  byte = getchar()
  if (byte < 0) byte = -1
end subroutine get_byte

subroutine put_byte(byte)
  use, intrinsic :: iso_c_binding, only: c_int
  implicit none
  integer, intent(in) :: byte
  integer(c_int) :: ignored
  interface
    function putchar(c) bind(c) result(r)
      import :: c_int
      integer(c_int), value :: c
      integer(c_int) :: r
    end function putchar
  end interface
  ignored = putchar(iand(byte, 255))
end subroutine put_byte

subroutine put_error_byte(byte)
  use, intrinsic :: iso_fortran_env, only: error_unit
  implicit none
  integer, intent(in) :: byte
  if (byte == 10) then
    write (error_unit, '(a)') ''
  else
    write (error_unit, '(a)', advance='no') achar(byte)
  end if
end subroutine put_error_byte
