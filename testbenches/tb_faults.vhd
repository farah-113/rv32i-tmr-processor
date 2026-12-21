----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/11/2026 07:06:35 PM
-- Design Name: 
-- Module Name: tb_tmr - Behavioral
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

entity tb_faults is
end entity tb_faults;

architecture sim of tb_faults is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal fin : boolean := false;

    signal ref_instr, ref_rdata : std_logic_vector(31 downto 0);

    signal ref_pc, ref_pc_next : std_logic_vector(31 downto 0);
    signal ref_dmem_addr, ref_dmem_wdata : std_logic_vector(31 downto 0);
    signal ref_dmem_we : std_logic;
    signal ref_wb_rd : std_logic_vector(4 downto 0);
    signal ref_wb_data : std_logic_vector(31 downto 0);
    signal ref_wb_we : std_logic;

    signal tmr_pc, tmr_pc_next : std_logic_vector(31 downto 0);
    signal tmr_dmem_addr, tmr_dmem_wdata : std_logic_vector(31 downto 0);
    signal tmr_dmem_we : std_logic;
    signal tmr_wb_rd : std_logic_vector(4 downto 0);
    signal tmr_wb_data : std_logic_vector(31 downto 0);
    signal tmr_wb_we : std_logic;
    
    signal fi_en_a, fi_en_b, fi_en_c : std_logic := '0';

    signal fi_target : std_logic_vector(2 downto 0) := "000";

    signal fi_mask : std_logic_vector(31 downto 0) := x"00000000";

begin

    clk <= not clk after 5 ns when not fin else '0';

    u_ref_rom : entity work.instruction_memory
        port map (
            addr => ref_pc,
            instr => ref_instr
        );

    u_ref_ram : entity work.data_memory
        port map (
            clk => clk,
            we => ref_dmem_we,
            addr => ref_dmem_addr,
            wdata => ref_dmem_wdata,
            rdata => ref_rdata
        );

    u_ref_core : entity work.core
        port map (
            clk => clk,
            rst => rst,
            instr => ref_instr,
            dmem_rdata => ref_rdata,

            vote_pc_next => ref_pc_next,
            vote_wb_rd => ref_wb_rd,
            vote_wb_data => ref_wb_data,
            vote_wb_we => ref_wb_we,

            pc => ref_pc,
            pc_next => ref_pc_next,
            dmem_addr => ref_dmem_addr,
            dmem_wdata => ref_dmem_wdata,
            dmem_we => ref_dmem_we,
            wb_rd => ref_wb_rd,
            wb_data => ref_wb_data,
            wb_we => ref_wb_we
        );

    u_tmr : entity work.tmr_top
        port map (
            clk => clk,
            rst => rst,

            pc => tmr_pc,
            pc_next => tmr_pc_next,
            dmem_addr => tmr_dmem_addr,
            dmem_wdata => tmr_dmem_wdata,
            dmem_we => tmr_dmem_we,
            wb_rd => tmr_wb_rd,
            wb_data => tmr_wb_data,
            wb_we => tmr_wb_we,
            
            fi_en_a => fi_en_a,
            fi_target_a => fi_target,
            fi_mask_a => fi_mask,

            fi_en_b => fi_en_b,
            fi_target_b => fi_target,
            fi_mask_b => fi_mask,

            fi_en_c => fi_en_c,
            fi_target_c => fi_target,
            fi_mask_c => fi_mask
        );

    process

        variable checks : natural := 0;

        procedure check(condition : boolean; msg : string) is
        begin
            checks := checks + 1;

            assert condition
                report msg
                severity failure;
        end procedure;

    begin

        wait until rising_edge(clk);
        wait until falling_edge(clk);
        rst <= '0';

for i in 1 to 26 loop

    fi_en_a <= '0';
    fi_en_b <= '0';
    fi_en_c <= '0';

    case i is

        when 3 =>
            fi_en_a <= '1';
            fi_target <= "011";
            fi_mask <= x"00000001";

        when 4 =>
            fi_en_b <= '1';
            fi_target <= "010";
            fi_mask <= x"40000000";

        when 13 =>
            fi_en_c <= '1';
            fi_target <= "100";
            fi_mask <= x"00000002";

        when others =>
            null;

    end case;

    wait for 1 ns;

            check(tmr_pc = ref_pc,
                  "PC mismatch");

            check(tmr_pc_next = ref_pc_next,
                  "Next PC mismatch");

            check(tmr_dmem_addr = ref_dmem_addr,
                  "Memory address mismatch");

            check(tmr_dmem_wdata = ref_dmem_wdata,
                  "Memory write data mismatch");

            check(tmr_dmem_we = ref_dmem_we,
                  "Memory write enable mismatch");

            check(tmr_wb_rd = ref_wb_rd,
                  "Destination register mismatch");

            check(tmr_wb_data = ref_wb_data,
                  "Write-back data mismatch");

            check(tmr_wb_we = ref_wb_we,
                  "Register write enable mismatch");

            report "Cycle " & integer'image(i) &
                   ": PASSED"
                   severity note;

            wait until rising_edge(clk);
            wait until falling_edge(clk);

        end loop;

        check(tmr_pc = x"00000074",
              "TMR did not reach final loop");

        report "tb_faults: PASSED (" &
               integer'image(checks) &
               " checks)"
               severity note;

        fin <= true;
        wait;

    end process;

end architecture sim;
