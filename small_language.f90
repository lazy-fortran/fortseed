! The second common part of the first stages, for languages in which every value is a number, true or false, or an array with its
! length: the meaning of names, functions with their arguments and variables, expressions. Written in the Fortran of F0, on top of
! first_stage.f90. F1 does not use it, because its values have more types.
!
! Each first stage has its own copy of binary and arguments: they call the expressions of the language, and F0
! cannot pass a procedure.
!
! Arguments are pushed from left to right, 8 bytes each. An array or text is pushed as its address, then its length.
module small_language
  use first_stage
  implicit none

  integer, parameter :: t_none = 0, t_number = 1, t_truth = 2, t_array = 3, t_struct = 4
  integer :: truth                               ! type of a comparison. t_number in languages without a type for it

  ! The present expression: in memory at the register x_base + x_distance, or for x_base = x_value in t0. Then t1 contains the
  ! length of an array
  integer, parameter :: x_value = -1
  integer :: x_type, x_base, x_distance

  ! What a name means outside of functions
  integer, parameter :: c_constant = 1, c_variable = 2, c_array = 3, c_function = 4
  integer :: last_word                           ! the names up to this one are words of the language
  integer :: class(name_limit)                   ! 0 for an unknown name
  integer :: type(name_limit)                    ! of the variable or of the result
  integer :: place(name_limit)                   ! distance from t6, value of a constant, or the token behind the name of a function
  integer :: size(name_limit)                    ! elements of an array, or the types of all arguments, see signature
  integer :: globals

  ! In the present function
  integer :: local_place(name_limit)             ! distance from t7, 0 for an unknown name
  integer :: local_type(name_limit)
  integer :: locals, local_name(name_limit)
  integer :: frame, result_type

contains

  ! ====== Tokens ======

  subroutine character_in_quotes(c)
    integer, intent(out) :: c
    c = source(at)
    if (c < 0 .or. c == line_end) call error('quote missing')
    at = at + 1
    if (c /= ichar('\')) return
    c = source(at)
    at = at + 1
    if (c == ichar('n')) then
      c = line_end
    else if (c == ichar('t')) then
      c = 9
    else if (c == ichar('0')) then
      c = 0
    else if (c /= ichar('\') .and. c /= quote .and. c /= ichar('"')) then
      call error('unknown character')
    end if
  end subroutine character_in_quotes

  subroutine read_character()
    integer :: c
    at = at + 1
    call character_in_quotes(c)
    if (source(at) /= quote) call error('quote missing')
    at = at + 1
    call add_token(k_number, c)
  end subroutine read_character

  subroutine read_text(has_end)                  ! its characters replace it in the source, with a 0 behind them for has_end
    logical, intent(in) :: has_end
    integer :: first, last, c, name
    at = at + 1
    first = at
    last = at - 1
    do while (source(at) /= ichar('"'))
      call character_in_quotes(c)
      last = last + 1
      source(last) = c
    end do
    at = at + 1
    if (has_end) then
      last = last + 1
      source(last) = 0
    end if
    call keep(first, last, name)
    call add_token(k_text, name)
  end subroutine read_text

  subroutine take_name(name)                     ! a name that is no word of the language
    integer, intent(out) :: name
    if (kind /= k_name .or. value <= last_word) call error('name expected')
    name = value
    call next_token()
  end subroutine take_name

  ! ====== Names outside of functions ======

  subroutine begin_program(its_last_word, its_truth)       ! when all tokens are read
    integer, intent(in) :: its_last_word, its_truth
    integer :: i
    last_word = its_last_word
    truth = its_truth
    do i = 1, names
      class(i) = 0
      local_place(i) = 0
    end do
    locals = 0
    globals = 512                                ! table of operations and memory of the runtime
    call go_to(1)
    call out_line('jump memory')
    call out_line(':start')
    call out_line('call f_main')
    if (truth /= t_number) call out_line('set t0 0')       ! only in C the result of main is the status
    call out_line('push t0')
    call out_line('call f_stop')
  end subroutine begin_program

  subroutine new_global(name, its_class, its_place)
    integer, intent(in) :: name, its_class, its_place
    if (class(name) /= 0) call error('name used twice')
    class(name) = its_class
    place(name) = its_place
  end subroutine new_global

  subroutine new_space(elements, its_place)      ! 8 bytes for each. 0 for a single value
    integer, intent(in) :: elements
    integer, intent(out) :: its_place
    if (elements > 50000000) call error('array too large')
    its_place = globals
    globals = globals + 8*elements
    if (elements == 0) globals = globals + 8
    if (globals > 1000000000) call error('too many bytes of variables')
  end subroutine new_space

  subroutine new_variable(name, its_type, elements)
    integer, intent(in) :: name, its_type, elements
    call new_global(name, c_variable, 0)
    if (elements > 0) class(name) = c_array
    type(name) = its_type
    size(name) = elements
    call new_space(elements, place(name))
  end subroutine new_variable

  subroutine new_function(name, signature, its_result)
    integer, intent(in) :: name, signature, its_result
    call new_global(name, c_function, 0)
    size(name) = signature
    type(name) = its_result
  end subroutine new_function

  subroutine host_functions(first)               ! get_byte put_byte put_error_byte stop, words that stand behind each other
    integer, intent(in) :: first
    integer :: name
    call new_function(first, 1, t_number)
    do name = first + 1, first + 3
      call new_function(name, signature_with(1, t_number), t_none)
    end do
  end subroutine host_functions

  subroutine constant(n)
    integer, intent(out) :: n
    n = value
    if (kind == k_name) then
      if (class(value) /= c_constant) call error('constant expected')
      n = place(value)
    else if (kind /= k_number) then
      call error('constant expected')
    end if
    call next_token()
  end subroutine constant

  ! ====== Functions ======

  pure function signature_with(signature, its_type) result(r)        ! one more argument. 1: none, 0: too many
    integer, intent(in) :: signature, its_type
    integer :: r
    r = 0
    if (signature > 0 .and. signature < 400000000) r = 5*signature + its_type
  end function signature_with

  pure function bytes(its_type) result(r)        ! of an argument. There is only one struct, so nothing has to be pushed for it
    integer, intent(in) :: its_type
    integer :: r
    r = 8
    if (its_type == t_array) r = 16
    if (its_type == t_struct) r = 0
  end function bytes

  subroutine new_local(name, its_place, its_type)
    integer, intent(in) :: name, its_place, its_type
    if (local_place(name) /= 0) call error('name used twice')
    local_place(name) = its_place
    local_type(name) = its_type
    locals = locals + 1
    local_name(locals) = name
  end subroutine new_local

  subroutine new_argument(name, its_type)        ! the ones before it stand higher
    integer, intent(in) :: name, its_type
    integer :: i
    do i = 1, locals
      local_place(local_name(i)) = local_place(local_name(i)) + bytes(its_type)
    end do
    call new_local(name, 8 + bytes(its_type), its_type)
  end subroutine new_argument

  subroutine leave_scope(count)                  ! only the first names of the function stay known
    integer, intent(in) :: count
    do while (locals > count)
      local_place(local_name(locals)) = 0
      locals = locals - 1
    end do
  end subroutine leave_scope

  subroutine end_head(name, signature, its_result)         ! goes on behind the body, which is translated later
    integer, intent(in) :: name, signature, its_result
    integer :: depth
    if (signature == 0) call error('too many arguments')
    size(name) = signature
    type(name) = its_result
    call leave_scope(0)
    call expect('{')
    depth = 1
    do while (depth > 0)
      if (is('{')) depth = depth + 1
      if (is('}')) depth = depth - 1
      if (kind == k_end) call error('} expected')
      call next_token()
    end do
  end subroutine end_head

  subroutine begin_body(label)
    integer, intent(out) :: label
    frame = 0
    call new_label(label)
    call out_number(':l', label)
  end subroutine begin_body

  subroutine end_body(name, label)               ! the size of the frame is known here only
    integer, intent(in) :: name, label
    call out_leave()
    call leave_scope(0)
    call out_name(':f_', name)
    call out_line('push t7')
    call out_line('stack_to t7')
    call out_number('reserve ', frame)
    call out_number('jump l', label)
  end subroutine end_body

  subroutine new_copy(its_place)                 ! of t0 in the frame
    integer, intent(out) :: its_place
    frame = frame + 8
    its_place = -frame
    call out_memory('store64 t0 t', 7, its_place)
  end subroutine new_copy

  ! ====== Expressions ======

  subroutine set_value(its_type)                 ! the expression is what stands in t0
    integer, intent(in) :: its_type
    x_type = its_type
    x_base = x_value
  end subroutine set_value

  subroutine set_place(its_type, its_base, its_distance)
    integer, intent(in) :: its_type, its_base, its_distance
    x_type = its_type
    x_base = its_base
    x_distance = its_distance
  end subroutine set_place

  subroutine set_number(n)
    integer, intent(in) :: n
    call out_number('set t0 ', n)
    call set_value(t_number)
  end subroutine set_number

  subroutine to_value(wanted)                    ! of this type
    integer, intent(in) :: wanted
    if (x_type /= wanted) call error('wrong type')
    if (x_base /= x_value) call out_memory('load64 t0 t', x_base, x_distance)
    x_base = x_value
  end subroutine to_value

  subroutine store(its_base, its_distance)       ! t0 to this place. An address for the base 0 was pushed
    integer, intent(in) :: its_base, its_distance
    if (its_base == 0) then
      call out_line('pop t1')
      call out_memory('store64 t0 t', 1, its_distance)
    else
      call out_memory('store64 t0 t', its_base, its_distance)
    end if
  end subroutine store

  subroutine push_place()                        ! before the value for it is calculated
    if (x_base == x_value) call error('no variable on the left')
    if (x_base == 0) call out_line('push t0')
  end subroutine push_place

  subroutine variable(name)                      ! or a constant
    integer, intent(in) :: name
    if (local_place(name) /= 0) then
      call set_place(local_type(name), 7, local_place(name))
      if (x_type == t_array) then
        call out_memory('load64 t0 t', 7, local_place(name))
        call out_memory('load64 t1 t', 7, local_place(name) - 8)
        x_base = x_value
      end if
    else if (class(name) == c_constant) then
      call set_number(place(name))
    else if (class(name) == c_variable) then
      call set_place(type(name), 6, place(name))
    else
      call error('unknown name')
    end if
  end subroutine variable

  subroutine element(its_type, its_place, elements)        ! of an array outside of functions. t0 contains its index
    integer, intent(in) :: its_type, its_place, elements
    call out_number('set t1 ', elements)
    call out_check('jump_outside t0 t1 c')
    call out_line('set t1 3')
    call out_line('shift_left t0 t1')
    call out_line('add t0 t6')
    call set_place(its_type, 0, its_place)
  end subroutine element

  subroutine argument_element(name, shift)       ! of an array argument: index to address in t0. 2**shift bytes each
    integer, intent(in) :: name, shift
    if (local_type(name) /= t_array) call error('no array')
    call out_memory('load64 t1 t', 7, local_place(name) - 8)
    call out_check('jump_outside t0 t1 c')
    if (shift > 0) call out_number('set t1 ', shift)
    if (shift > 0) call out_line('shift_left t0 t1')
    call out_memory('load64 t1 t', 7, local_place(name))
    call out_line('add t0 t1')
  end subroutine argument_element

  subroutine push_argument()
    if (x_type == t_struct) return
    call to_value(x_type)
    call out_line('push t0')
    if (x_type == t_array) call out_line('push t1')
  end subroutine push_argument

  subroutine end_call(name, signature, its_bytes)
    integer, intent(in) :: name, signature, its_bytes
    if (local_place(name) /= 0 .or. class(name) /= c_function) call error('no function')
    if (signature /= size(name)) call error('wrong arguments')
    call out_name('call f_', name)
    call out_number('drop ', its_bytes)
    call set_value(type(name))
  end subroutine end_call

  subroutine negate()
    call to_value(t_number)
    call out_line('copy t1 t0')
    call out_line('set t0 0')
    call out_line('subtract t0 t1')
  end subroutine negate

  subroutine invert()
    call to_value(truth)
    call out_zero()
  end subroutine invert

  ! An operator between two values. For || (level 1) and && (level 2) the right one is calculated only if the left one
  ! does not decide

  subroutine left_side(level, label)
    integer, intent(in) :: level
    integer, intent(out) :: label
    label = 0
    if (level <= 2) then
      call to_value(truth)
      call new_label(label)
      if (level == 1) call out('jump_is_not')
      if (level == 2) call out('jump_is')
      call out_number(' t0 0 l', label)
    else
      call to_value(t_number)
      call out_line('push t0')
    end if
    call next_token()
  end subroutine left_side

  subroutine right_side(level, label, operator)
    integer, intent(in) :: level, label, operator
    integer :: second
    if (level <= 2) then
      call to_value(truth)
      call out_number(':l', label)
      if (truth == t_number) then                ! 1 for every number but 0
        call out_zero()
        call out_line('equal t0 t1')
      end if
    else
      call to_value(t_number)
      call out_line('copy t1 t0')
      call out_line('pop t0')
      call out_operator(operator)
      second = operator/256 - 1
      if (second == ichar('=') .or. operator == ichar('<') + 256 .or. operator == ichar('>') + 256) x_type = truth
    end if
  end subroutine right_side

end module small_language
