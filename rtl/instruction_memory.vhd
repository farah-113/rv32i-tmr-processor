----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/16/2026 01:37:05 AM
-- Design Name: 
-- Module Name: instruction_memory - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.std_logic_unsigned.all;
use work.rv32i_pkg.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity instruction_memory is
  port (
    addr  : in  std_logic_vector(31 downto 0);
    instr : out std_logic_vector(31 downto 0)
  );
end entity instruction_memory;

architecture behavioural of instruction_memory is

  type tROM is array (0 to 255) of std_logic_vector(31 downto 0);
  constant ROM : tROM := (
    0  => x"00500093", -- 0x00: addi x1, x0, 5
    1  => x"00700113", -- 0x04: addi x2, x0, 7

    -- R-type instructions
    2  => x"002081B3", -- 0x08: add x3, x1, x2
    3  => x"40208233", -- 0x0C: sub x4, x1, x2
    4  => x"0020F2B3", -- 0x10: and x5, x1, x2
    5  => x"0020E333", -- 0x14: or  x6, x1, x2
    6  => x"0020C3B3", -- 0x18: xor x7, x1, x2
    7  => x"00122433", -- 0x1C: slt x8, x4, x1

    -- I-type arithmetic and logic
    8  => x"00317493", -- 0x20: andi x9, x2, 3
    9  => x"0080E513", -- 0x24: ori  x10, x1, 8
    10 => x"00209593", -- 0x28: slli x11, x1, 2
    11 => x"00125613", -- 0x2C: srli x12, x4, 1

    -- Memory instructions
    12 => x"00302023", -- 0x30: sw x3, 0(x0)
    13 => x"00002683", -- 0x34: lw x13, 0(x0)

    -- U-type instructions
    14 => x"12345737", -- 0x38: lui x14, 0x12345
    15 => x"00001797", -- 0x3C: auipc x15, 1

    -- Conditional branches
    16 => x"00D18463", -- 0x40: beq x3, x13, 8
    17 => x"00100F93", -- 0x44: addi x31, x0, 1 (skip)

    18 => x"00209463", -- 0x48: bne x1, x2, 8
    19 => x"00200F93", -- 0x4C: addi x31, x0, 2 (skip)

    20 => x"00124463", -- 0x50: blt x4, x1, 8
    21 => x"00300F93", -- 0x54: addi x31, x0, 3 (skip)

    -- Unconditional jumps
    22 => x"0080086F", -- 0x58: jal x16, 8
    23 => x"00400F93", -- 0x5C: addi x31, x0, 4 (skip)

    24 => x"06D00893", -- 0x60: addi x17, x0, 109
    25 => x"00088967", -- 0x64: jalr x18, 0(x17)
    26 => x"00500F93", -- 0x68: addi x31, x0, 5 (skip)

    -- Store final results
    27 => x"00C02223", -- 0x6C: sw x12, 4(x0)
    28 => x"01F02423", -- 0x70: sw x31, 8(x0)

    -- Infinite loop
    29 => x"0000006F", -- 0x74: jal x0, 0

    others => NOP_INSTR
);

begin

  instr <= ROM(conv_integer(addr(9 downto 2)));

end behavioural;