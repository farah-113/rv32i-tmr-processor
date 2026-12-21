----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/13/2026 10:54:51 PM
-- Design Name: 
-- Module Name: rv32i_fpga - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;


entity rv32i_fpga is
    Port (
        clk : in std_logic;
        btn : in std_logic_vector(4 downto 0);
        sw  : in std_logic_vector(15 downto 0);
        led : out std_logic_vector(15 downto 0);
        an  : out std_logic_vector(7 downto 0);
        cat : out std_logic_vector(6 downto 0);
        dp  : out std_logic
    );
end rv32i_fpga;

architecture Behavioral of rv32i_fpga is

    signal en, rst : std_logic;

    signal instruction : std_logic_vector(31 downto 0);
    signal pc, pc_next : std_logic_vector(31 downto 0);
    signal alures, memdata : std_logic_vector(31 downto 0);
    signal writedata, wbdata : std_logic_vector(31 downto 0);

    signal wb_a, wb_b, wb_c : std_logic_vector(31 downto 0);
    signal alu_a, alu_b, alu_c : std_logic_vector(31 downto 0);
    signal pc_a, pc_b, pc_c : std_logic_vector(31 downto 0);

    signal rd : std_logic_vector(4 downto 0);
    signal regwrite, memwrite, disagree : std_logic;

    signal ssd_data : std_logic_vector(31 downto 0);

begin

    monopulse_step : entity work.MPG
        port map (
            btn => btn(0),
            clk => clk,
            enable => en
        );

    monopulse_reset : entity work.MPG
        port map (
            btn => btn(1),
            clk => clk,
            enable => rst
        );

    processor : entity work.tmr_top
       port map (
            clk => clk,
            rst => rst,
            step_en => en,

            fi_en_a => '0',
            fi_en_b => '0',
            fi_en_c => '0',

            instruction_out => instruction,
            mem_data_out => memdata,

            pc => pc,
            pc_next => pc_next,
            dmem_addr => alures,
            dmem_wdata => writedata,
            dmem_we => memwrite,
            wb_rd => rd,
            wb_data => wbdata,
            wb_we => regwrite,

            core_disagree => disagree,

            wb_data_a_out => wb_a,
            wb_data_b_out => wb_b,
            wb_data_c_out => wb_c,

            alu_a_out => alu_a,
            alu_b_out => alu_b,
            alu_c_out => alu_c,

            pc_a_out => pc_a,
            pc_b_out => pc_b,
            pc_c_out => pc_c
        );

    with sw(3 downto 0) select
        ssd_data <= instruction when "0000",
                    pc          when "0001",
                    pc_next     when "0010",
                    alures      when "0011",
                    writedata   when "0100",
                    memdata     when "0101",
                    wbdata      when "0110",
                    wb_a        when "0111",
                    wb_b        when "1000",
                    wb_c        when "1001",
                    alu_a       when "1010",
                    alu_b       when "1011",
                    alu_c       when "1100",
                    pc_a        when "1101",
                    pc_b        when "1110",
                    pc_c        when "1111",
                    x"00000000" when others;

    display_unit : entity work.SSD
        port map (
            clk => clk,
            digits => ssd_data,
            an => an,
            cat => cat
        );

    led(0) <= regwrite;
    led(1) <= memwrite;
    led(2) <= disagree;
    led(3) <= '1' when pc = x"00000074" else '0';

    led(8 downto 4) <= rd;
    led(15 downto 9) <= (others => '0');

    dp <= '1';

end Behavioral;
