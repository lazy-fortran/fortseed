! The common part of the first stages of all languages: the source, names, tokens, errors and the instructions that all of them
! need. Written in the Fortran of F0.
!
! A first stage reads all tokens, then translates them in one pass. The translated program: t6 = variables outside of procedures,
! t7 = frame of the present procedure, values in t0, the right side of an operator in t1.
module first_stage
  implicit none
  external :: get_byte, put_byte, put_error_byte

  ! The source: the words of the language, then the program, then two negative numbers
  integer, parameter :: line_end = 10, quote = 39, source_limit = 4000000
  integer :: source(source_limit), length
  integer :: at, line                            ! the next character and its line. Later line belongs to the present token

  ! Names. Texts and long numbers are kept in the same way. The words of the language are the first ones
  integer, parameter :: name_limit = 30000, hash_limit = 16384
  integer :: names, name_first(name_limit), name_length(name_limit), name_next(name_limit), hash_name(hash_limit)

  ! Tokens. The kind of symbols is c + 256 for the character c, c + 256 + 256*d for two characters
  integer, parameter :: k_end = 0, k_line = 1, k_name = 2, k_text = 3, k_number = 4
  integer, parameter :: token_limit = 1500000
  integer :: tokens, token_kind(token_limit), token_value(token_limit), token_line(token_limit)
  integer :: token, kind, value                  ! the present one. value: a number, or the number of the name or text
  logical :: taken                               ! result of take

  integer :: labels
  integer, parameter :: line_limit = 100000
  logical :: line_checked(line_limit)            ! a check of this line can stop the program

contains

  subroutine begin()
    integer :: i
    length = 0
    at = 1
    line = 1
    names = 0
    tokens = 0
    kind = k_end
    labels = 0
    do i = 1, hash_limit
      hash_name(i) = 0
    end do
    do i = 1, line_limit
      line_checked(i) = .false.
    end do
  end subroutine begin

  ! ====== Output ======

  subroutine out(s)
    character(len=*), intent(in) :: s
    integer :: i
    do i = 1, len(s)
      call put_byte(ichar(s(i:i)))
    end do
  end subroutine out

  subroutine out_line(s)
    character(len=*), intent(in) :: s
    call out(s)
    call put_byte(line_end)
  end subroutine out_line

  recursive subroutine out_hex(n)                ! 0 or more
    integer, intent(in) :: n
    integer :: digit
    if (n > 15) call out_hex(n/16)
    digit = mod(n, 16)
    if (digit < 10) then
      call put_byte(ichar('0') + digit)
    else
      call put_byte(ichar('a') + digit - 10)
    end if
  end subroutine out_hex

  subroutine out_number(s, n)                    ! an instruction with a number at its end
    character(len=*), intent(in) :: s
    integer, intent(in) :: n
    call out(s)
    call out_hex(n)
    call put_byte(line_end)
  end subroutine out_number

  subroutine out_signed(s, n)                    ! the same with 32 bits, for a number that may be negative
    character(len=*), intent(in) :: s
    integer, intent(in) :: n
    integer :: shift
    call out(s)
    do shift = 28, 0, -4
      call out_hex(iand(ishft(n, -shift), 15))
    end do
    call put_byte(line_end)
  end subroutine out_signed

  subroutine out_memory(s, base, distance)       ! an instruction with an address: number of a register, distance
    character(len=*), intent(in) :: s
    integer, intent(in) :: base, distance
    call out(s)
    call out_hex(base)
    call out_signed(' ', distance)
  end subroutine out_memory

  subroutine out_name(s, name)                   ! an instruction with a name at its end
    character(len=*), intent(in) :: s
    integer, intent(in) :: name
    integer :: i
    call out(s)
    do i = 0, name_length(name) - 1
      call put_byte(source(name_first(name) + i))
    end do
    call put_byte(line_end)
  end subroutine out_name

  subroutine new_label(label)
    integer, intent(out) :: label
    labels = labels + 1
    label = labels
  end subroutine new_label

  subroutine out_text(name, behind)              ! address in t0, length in t1. The characters stand between the instructions
    integer, intent(in) :: name
    character(len=*), intent(in) :: behind       ! bytes behind each character
    integer :: label, i, c
    call new_label(label)
    call out_number('jump l', label)
    call out_number(':d', label)
    do i = 0, name_length(name) - 1
      c = source(name_first(name) + i)
      call out_hex(c/16)
      call out_hex(mod(c, 16))
      call out_line(behind)
    end do
    call out_number(':l', label)
    call out_number('address t0 d', label)
    call out_number('set t1 ', name_length(name))
  end subroutine out_text

  subroutine out_check(s)                        ! a jump out of the program, which then shows the line
    character(len=*), intent(in) :: s
    call out_number(s, line)
    line_checked(line) = .true.
  end subroutine out_check

  subroutine out_zero()                          ! t0 = 1 for 0, 0 for everything else
    call out_line('set t1 0')
    call out_line('equal t0 t1')
  end subroutine out_zero

  subroutine out_operator(operator)              ! t0 = t0 operator t1, for the kind of a symbol
    integer, intent(in) :: operator
    integer :: c, d
    c = mod(operator, 256)
    d = operator/256 - 1                         ! the second character, 0 if there is none
    if (d == 0) then
      if (c == ichar('/') .or. c == ichar('%')) call out_check('jump_is t1 0 c')
      if (c == ichar('*')) call out_line('multiply t0 t1')
      if (c == ichar('/')) call out_line('divide t0 t1')
      if (c == ichar('%')) call out_line('remainder t0 t1')
      if (c == ichar('+')) call out_line('add t0 t1')
      if (c == ichar('-')) call out_line('subtract t0 t1')
      if (c == ichar('&')) call out_line('and t0 t1')
      if (c == ichar('<')) call out_line('less t0 t1')
      if (c == ichar('>')) call out_line('less_equal t0 t1')
      if (c == ichar('>')) call out_zero()
    else if (d == ichar('=')) then
      if (c == ichar('<')) call out_line('less_equal t0 t1')
      if (c == ichar('>')) call out_line('less t0 t1')
      if (c == ichar('=') .or. c == ichar('!') .or. c == ichar('/')) call out_line('equal t0 t1')
      if (c == ichar('>') .or. c == ichar('!') .or. c == ichar('/')) call out_zero()
    else
      call out_line('set t2 40')                 ! a shift by 64 bits or more is no single instruction
      call out_check('jump_outside t1 t2 c')
      if (c == ichar('<')) call out_line('shift_left t0 t1')
      if (c == ichar('>')) then                  ! shift_right fills with zeros, so a negative number is inverted before and after
        call out_line('set t2 0')
        call out_line('copy t3 t0')
        call out_line('less t3 t2')
        call out_line('subtract t2 t3')
        call out_line('xor t0 t2')
        call out_line('shift_right t0 t1')
        call out_line('xor t0 t2')
      end if
    end if
  end subroutine out_operator

  subroutine out_leave()                         ! the present procedure
    call out_line('stack_from t7')
    call out_line('pop t7')
    call out_line('return')
  end subroutine out_leave

  subroutine out_end(bytes)                      ! the memory for variables, before the program begins at :start. Then the checks
    integer, intent(in) :: bytes
    integer :: i
    call out_line(':memory')
    call out_line('copy t5 t0')
    call out_number('set t0 ', bytes)
    call out_line('load64 t1 t5 18')
    call out_line('call_address t1')
    call out_line('copy t6 t0')
    call out_line('store64 t5 t6 0')
    call out_line('jump start')
    do i = 1, line_limit
      if (line_checked(i)) then
        call out_number(':c', i)
        call out_number('set t3 ', i)
        call out_line('jump x_outside')
      end if
    end do
  end subroutine out_end

  ! ====== Errors ======

  subroutine error(reason)
    character(len=*), intent(in) :: reason
    integer :: i
    call error_text('line ')
    call error_number(line)
    call error_text(': ')
    call error_text(reason)
    if (kind == k_name) then
      call error_text(', near: ')
      do i = 0, name_length(value) - 1
        call put_error_byte(source(name_first(value) + i))
      end do
    end if
    call put_error_byte(line_end)
    stop 1
  end subroutine error

  subroutine error_text(s)
    character(len=*), intent(in) :: s
    integer :: i
    do i = 1, len(s)
      call put_error_byte(ichar(s(i:i)))
    end do
  end subroutine error_text

  recursive subroutine error_number(n)
    integer, intent(in) :: n
    if (n > 9) call error_number(n/10)
    call put_error_byte(ichar('0') + mod(n, 10))
  end subroutine error_number

  subroutine limit(n, most)
    integer, intent(in) :: n, most
    if (n > most) call error('program too large')
  end subroutine limit

  ! ====== Names ======

  subroutine add_source(c)
    integer, intent(in) :: c
    length = length + 1
    call limit(length, source_limit - 2)
    source(length) = c
  end subroutine add_source

  pure function is_digit(c) result(yes)
    integer, intent(in) :: c
    logical :: yes
    yes = c >= ichar('0') .and. c <= ichar('9')
  end function is_digit

  pure function is_letter(c) result(yes)
    integer, intent(in) :: c
    logical :: yes
    yes = c >= ichar('a') .and. c <= ichar('z') .or. c >= ichar('A') .and. c <= ichar('Z') .or. c == ichar('_')
  end function is_letter

  subroutine keep(first, last, name)             ! these characters of the source. The same ones get the same number
    integer, intent(in) :: first, last
    integer, intent(out) :: name
    integer :: hash, i
    hash = 0
    do i = first, last
      hash = iand(31*hash + source(i), hash_limit - 1)
    end do
    name = hash_name(hash + 1)
    do while (name /= 0)
      if (name_length(name) == last - first + 1) then
        do i = first, last
          if (source(name_first(name) + i - first) /= source(i)) exit
        end do
        if (i > last) return
      end if
      name = name_next(name)
    end do
    names = names + 1
    call limit(names, name_limit)
    name = names
    name_first(name) = first
    name_length(name) = last - first + 1
    name_next(name) = hash_name(hash + 1)
    hash_name(hash + 1) = name
  end subroutine keep

  subroutine enter_words(s)                      ! the words of the language, a blank behind each
    character(len=*), intent(in) :: s
    integer :: i, first, name
    first = length + 1
    do i = 1, len(s)
      call add_source(ichar(s(i:i)))
      if (s(i:i) == ' ') then
        call keep(first, length - 1, name)
        first = length + 1
      end if
    end do
  end subroutine enter_words

  subroutine read_source()
    integer :: c
    at = length + 1
    call get_byte(c)
    do while (c >= 0)
      call add_source(c)
      call get_byte(c)
    end do
    source(length + 1) = -1
    source(length + 2) = -1
  end subroutine read_source

  ! ====== Reading tokens ======

  subroutine add_token(its_kind, its_value)
    integer, intent(in) :: its_kind, its_value
    tokens = tokens + 1
    call limit(tokens, token_limit)
    call limit(line, line_limit)
    token_kind(tokens) = its_kind
    token_value(tokens) = its_value
    token_line(tokens) = line
  end subroutine add_token

  subroutine skip_line()                         ! to the end of the line
    do while (source(at) /= line_end .and. source(at) >= 0)
      at = at + 1
    end do
  end subroutine skip_line

  subroutine read_name()
    integer :: first, name
    first = at
    do while (is_letter(source(at)) .or. is_digit(source(at)))
      at = at + 1
    end do
    call keep(first, at - 1, name)
    call add_token(k_name, name)
  end subroutine read_name

  subroutine read_number()                       ! at most 32 bits
    integer :: n, digit
    n = 0
    do while (is_digit(source(at)))
      digit = source(at) - ichar('0')
      if (n > (2147483647 - digit)/10) call error('number too large')
      n = 10*n + digit
      at = at + 1
    end do
    call add_token(k_number, n)
  end subroutine read_number

  subroutine read_symbol(two)                    ! with two characters if they stand in the list, which has a blank behind each pair
    character(len=*), intent(in) :: two
    integer :: c, i
    c = source(at)
    at = at + 1
    do i = 1, len(two), 3
      if (c == ichar(two(i:i)) .and. source(at) == ichar(two(i + 1:i + 1))) then
        call add_token(c + 256 + 256*source(at), 0)
        at = at + 1
        return
      end if
    end do
    call add_token(c + 256, 0)
  end subroutine read_symbol

  ! ====== The present token ======

  subroutine go_to(number)
    integer, intent(in) :: number
    token = number
    kind = token_kind(token)
    value = token_value(token)
    line = token_line(token)
  end subroutine go_to

  subroutine next_token()
    if (kind /= k_end) call go_to(token + 1)
  end subroutine next_token

  pure function is(s) result(yes)                     ! this symbol of one or two characters stands here
    character(len=*), intent(in) :: s
    logical :: yes
    integer :: wanted
    wanted = ichar(s(1:1)) + 256
    if (len(s) == 2) wanted = wanted + 256*ichar(s(len(s):len(s)))
    yes = kind == wanted
  end function is

  pure function is_word(word) result(yes)             ! the name or word with this number stands here
    integer, intent(in) :: word
    logical :: yes
    yes = kind == k_name .and. value == word
  end function is_word

  subroutine take(s)                             ! taken = this symbol stood here
    character(len=*), intent(in) :: s
    taken = is(s)
    if (taken) call next_token()
  end subroutine take

  subroutine take_word(word)
    integer, intent(in) :: word
    taken = is_word(word)
    if (taken) call next_token()
  end subroutine take_word

  subroutine expect_word(word)
    integer, intent(in) :: word
    call take_word(word)
    if (.not. taken) call error('another word expected')
  end subroutine expect_word

  subroutine take_end(s)                         ! taken = the list ends here with s, otherwise a comma stood here
    character(len=*), intent(in) :: s
    if (.not. is(s)) call expect(',')
    call take(s)
  end subroutine take_end

  subroutine expect(s)
    character(len=*), intent(in) :: s
    call take(s)
    if (taken) return
    call error_text('missing: ')
    call error_text(s)
    call error_text('  ')
    call error('syntax')
  end subroutine expect
end module first_stage
