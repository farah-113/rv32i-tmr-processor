----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/11/2026 07:00:55 PM
-- Design Name: 
-- Module Name: tb_core - Behavioral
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



library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_core is
end entity tb_core;

architecture sim of tb_core is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal fin : boolean := false;

    signal pc, pc_next, instr : std_logic_vector(31 downto 0);
    signal dmem_addr, dmem_wdata, dmem_rdata :
        std_logic_vector(31 downto 0);
    signal dmem_we : std_logic;

    signal wb_rd : std_logic_vector(4 downto 0);
    signal wb_data : std_logic_vector(31 downto 0);
    signal wb_we : std_logic;

    signal inspect : boolean := false;
    signal inspect_addr, ram_addr :
        std_logic_vector(31 downto 0) := (others => '0');

begin

    clk <= not clk after 5 ns when not fin else '0';

    ram_addr <= inspect_addr when inspect else dmem_addr;

    u_rom : entity work.instruction_memory
        port map (
            addr => pc,
            instr => instr
        );

    u_ram : entity work.data_memory
        port map (
            clk => clk,
            we => dmem_we,
            addr => ram_addr,
            wdata => dmem_wdata,
            rdata => dmem_rdata
        );

    u_core : entity work.core
        port map (
            clk => clk,
            rst => rst,
            instr => instr,
            dmem_rdata => dmem_rdata,

            vote_pc_next => pc_next,
            vote_wb_rd => wb_rd,
            vote_wb_data => wb_data,
            vote_wb_we => wb_we,

            pc => pc,
            pc_next => pc_next,
            dmem_addr => dmem_addr,
            dmem_wdata => dmem_wdata,
            dmem_we => dmem_we,
            wb_rd => wb_rd,
            wb_data => wb_data,
            wb_we => wb_we
        );

    process

        variable checks : natural := 0;

        procedure check_step(
            name : string;
            expected_pc : std_logic_vector(31 downto 0);
            expected_next : std_logic_vector(31 downto 0);
            rd : integer := -1;
            value : std_logic_vector(31 downto 0) := x"00000000";
            store : boolean := false;
            address : std_logic_vector(31 downto 0) := x"00000000"
        ) is
        begin

            wait for 1 ns;

            assert pc = expected_pc
                report name & ": incorrect PC"
                severity failure;

            assert pc_next = expected_next
                report name & ": incorrect next PC"
                severity failure;

            if rd >= 0 then

                assert wb_we = '1'
                    report name & ": register write disabled"
                    severity failure;

                assert wb_rd = std_logic_vector(to_unsigned(rd, 5))
                    report name & ": incorrect destination register"
                    severity failure;

                assert wb_data = value
                    report name & ": incorrect write-back value"
                    severity failure;

            else

                assert wb_we = '0'
                    report name & ": unexpected register write"
                    severity failure;

            end if;

            if store then

                assert dmem_we = '1'
                    report name & ": memory write disabled"
                    severity failure;

                assert dmem_addr = address
                    report name & ": incorrect memory address"
                    severity failure;

                assert dmem_wdata = value
                    report name & ": incorrect memory data"
                    severity failure;

            else

                assert dmem_we = '0'
                    report name & ": unexpected memory write"
                    severity failure;

            end if;

            wait until rising_edge(clk);
            wait until falling_edge(clk);

            checks := checks + 1;

            report name & ": PASSED" severity note;

        end procedure;

        procedure check_ram(
            address : std_logic_vector(31 downto 0);
            value : std_logic_vector(31 downto 0)
        ) is
        begin
            inspect_addr <= address;
            wait for 1 ns;

            assert dmem_rdata = value
                report "Incorrect final RAM content"
                severity failure;
        end procedure;

    begin

        wait until rising_edge(clk);
        wait until falling_edge(clk);
        rst <= '0';

        check_step("ADDI x1", x"00000000", x"00000004", 1, x"00000005");
        check_step("ADDI x2", x"00000004", x"00000008", 2, x"00000007");

        check_step("ADD", x"00000008", x"0000000C", 3, x"0000000C");
        check_step("SUB", x"0000000C", x"00000010", 4, x"FFFFFFFE");
        check_step("AND", x"00000010", x"00000014", 5, x"00000005");
        check_step("OR",  x"00000014", x"00000018", 6, x"00000007");
        check_step("XOR", x"00000018", x"0000001C", 7, x"00000002");
        check_step("SLT", x"0000001C", x"00000020", 8, x"00000001");

        check_step("ANDI", x"00000020", x"00000024", 9, x"00000003");
        check_step("ORI",  x"00000024", x"00000028", 10, x"0000000D");
        check_step("SLLI", x"00000028", x"0000002C", 11, x"00000014");
        check_step("SRLI", x"0000002C", x"00000030", 12, x"7FFFFFFF");

        check_step("SW", x"00000030", x"00000034",
                   -1, x"0000000C", true, x"00000000");

        check_step("LW", x"00000034", x"00000038", 13, x"0000000C");

        check_step("LUI", x"00000038", x"0000003C", 14, x"12345000");
        check_step("AUIPC", x"0000003C", x"00000040", 15, x"0000103C");

        check_step("BEQ", x"00000040", x"00000048");
        check_step("BNE", x"00000048", x"00000050");
        check_step("BLT", x"00000050", x"00000058");

        check_step("JAL", x"00000058", x"00000060", 16, x"0000005C");

        check_step("ADDI x17", x"00000060", x"00000064", 17, x"0000006D");

        check_step("JALR", x"00000064", x"0000006C", 18, x"00000068");

        check_step("Store result", x"0000006C", x"00000070",
                   -1, x"7FFFFFFF", true, x"00000004");

        check_step("Store error marker", x"00000070", x"00000074",
                   -1, x"00000000", true, x"00000008");

        check_step("Final loop", x"00000074", x"00000074", 0, x"00000078");
        check_step("Final loop", x"00000074", x"00000074", 0, x"00000078");

        fin <= true;
        inspect <= true;

        check_ram(x"00000000", x"0000000C");
        check_ram(x"00000004", x"7FFFFFFF");
        check_ram(x"00000008", x"00000000");

        report "tb_core: PASSED (" & integer'image(checks) &
               " instruction cycles and 3 final RAM checks)"
               severity note;

        wait;

    end process;

end architecture sim;
