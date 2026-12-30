! A2 against GNU as, all instructions. For RISC-V and ARM both write the same bytes. For x86-64 as chooses shorter forms of some numbers, so
! the bytes and the addresses of jumps differ, but both must disassemble to the same instructions.
program instructions
  use fortseed_tools, only: build, fail, newline, next_processor, output_line, output_of, processor, run, starter, work
  implicit none
  integer :: status

  do while (next_processor())
    call run(starter//build//'/a2 < tests/a2_instructions.a2 > '//work//'/ours')
    if (processor == 'x86_64') then
      call compare_lists()
    else
      call compare_bytes()
    end if
  end do

contains

  subroutine compare_lists()
    character(len=:), allocatable :: ours, theirs
    call run('as -o '//work//'/as.o tests/x86_64/a2_instructions.s && objcopy -O binary -j .text '//work//'/as.o '//work//'/theirs')
    ours = list('ours')
    theirs = list('theirs')
    if (count_lines(ours) < 50) call fail('no list of instructions', ours)
    if (len(ours) /= len(theirs) .or. ours /= theirs) call fail('other instructions than as', output_of( &
      'diff '//work//'/ours.list '//work//'/theirs.list', status))
    write (*, '(a)') 'A2 writes the instructions of as on x86_64'
  end subroutine compare_lists

  subroutine compare_bytes()
    character(len=:), allocatable :: tool
    tool = output_line('for t in '//processor//'-linux-gnu- '//processor//'-elf-; do '// &
                       'command -v ${t}as > /dev/null && echo $t; done; '// &
                       'test $(uname -m) != '//processor//' || echo " "; echo none')
    tool = tool(:index(tool//newline, newline) - 1)
    if (tool == 'none') then
      write (*, '(a)') 'NOT compared: no assembler for '//processor
      return
    end if
    tool = trim(tool)
    call run(tool//'as '//trim(merge('-march=rv64im', '             ', processor == 'riscv64'))// &
             ' -o '//work//'/as.o tests/'//processor//'/a2_instructions.s')
    call run(tool//'ld --no-relax -Ttext=0 -e 0 -o '//work//'/as.elf '//work//'/as.o')
    call run(tool//'objcopy -O binary -j .text '//work//'/as.elf '//work//'/theirs')
    call run('cmp '//work//'/ours '//work//'/theirs')
    write (*, '(a)') 'A2 writes the bytes of as on '//processor
  end subroutine compare_bytes

  function list(name) result(text)
    character(len=*), intent(in) :: name
    character(len=:), allocatable :: text
    character(len=*), parameter :: tab = '\t'
    call run('objdump -D -b binary -m i386:x86-64 -M intel '//work//'/'//name//" | sed -n 's/^ *[0-9a-f]*:"//tab// &
             '[0-9a-f ]*'//tab//"//p' | sed -E 's/^(j[a-z]+|call) +0x[0-9a-f]+/\1 NAME/; "// &
             "s/rip[+-]0x[0-9a-f]+\].*/rip NAME]/; s/[+]riz[*]1//; s/ +/ /g; s/ $//' > "//work//'/'//name//'.list')
    text = output_of('cat '//work//'/'//name//'.list')
  end function list

  pure function count_lines(text) result(count)
    character(len=*), intent(in) :: text
    integer :: count, i
    count = 0
    do i = 1, len(text)
      if (text(i:i) == newline) count = count + 1
    end do
  end function count_lines
end program instructions
