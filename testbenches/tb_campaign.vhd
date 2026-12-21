----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/11/2026 09:23:49 PM
-- Design Name: 
-- Module Name: tb_campaign - Behavioral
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

entity tb_campaign is
end entity tb_campaign;

architecture sim of tb_campaign is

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
    signal fi_index : std_logic_vector(4 downto 0) := "00000";
    signal fi_mask : std_logic_vector(31 downto 0) := x"00000000";

    signal core_disagree : std_logic;

    constant FULL_CAMPAIGN : boolean := true;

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
            rst => rst,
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

            fi_en_a => fi_en_a,
            fi_target_a => fi_target,
            fi_index_a => fi_index,
            fi_mask_a => fi_mask,

            fi_en_b => fi_en_b,
            fi_target_b => fi_target,
            fi_index_b => fi_index,
            fi_mask_b => fi_mask,

            fi_en_c => fi_en_c,
            fi_target_c => fi_target,
            fi_index_c => fi_index,
            fi_mask_c => fi_mask,

            pc => tmr_pc,
            pc_next => tmr_pc_next,
            dmem_addr => tmr_dmem_addr,
            dmem_wdata => tmr_dmem_wdata,
            dmem_we => tmr_dmem_we,
            wb_rd => tmr_wb_rd,
            wb_data => tmr_wb_data,
            wb_we => tmr_wb_we,

            core_disagree => core_disagree
        );

    process

        variable total : natural := 0;
        variable passed : natural := 0;
        variable failed : natural := 0;
        variable activated : natural := 0;
        variable masked : natural := 0;

        procedure run_trial(
            core_no : natural;
            target : natural;
            reg_no : natural;
            bit_pos : natural;
            fault_cycle : natural
        ) is

            variable bad : boolean := false;
            variable detected : boolean := false;
            variable mask : std_logic_vector(31 downto 0);

        begin

            fi_en_a <= '0';
            fi_en_b <= '0';
            fi_en_c <= '0';

            rst <= '1';

            wait until rising_edge(clk);
            wait until falling_edge(clk);

            rst <= '0';

            mask := (others => '0');
            mask(bit_pos) := '1';

            fi_target <= std_logic_vector(to_unsigned(target, 3));
            fi_index <= std_logic_vector(to_unsigned(reg_no, 5));
            fi_mask <= mask;

            for cycle in 1 to 26 loop

                fi_en_a <= '0';
                fi_en_b <= '0';
                fi_en_c <= '0';

                if cycle = fault_cycle then

                    case core_no is
                        when 0 => fi_en_a <= '1';
                        when 1 => fi_en_b <= '1';
                        when 2 => fi_en_c <= '1';
                        when others => null;
                    end case;

                end if;

                wait for 1 ns;

                if core_disagree = '1' then
                    detected := true;
                end if;

                if tmr_pc /= ref_pc or
                   tmr_pc_next /= ref_pc_next or
                   tmr_dmem_addr /= ref_dmem_addr or
                   tmr_dmem_wdata /= ref_dmem_wdata or
                   tmr_dmem_we /= ref_dmem_we or
                   tmr_wb_rd /= ref_wb_rd or
                   tmr_wb_data /= ref_wb_data or
                   tmr_wb_we /= ref_wb_we then

                    bad := true;

                end if;

                wait until rising_edge(clk);
                wait until falling_edge(clk);

            end loop;

            if tmr_pc /= x"00000074" or
               ref_pc /= x"00000074" then
                bad := true;
            end if;

            total := total + 1;

            if detected then
                activated := activated + 1;
            end if;

            if bad then

                failed := failed + 1;

                if failed <= 10 then

                    report "FAILED: core=" &
                        integer'image(core_no) &
                        " target=" & integer'image(target) &
                        " register=" & integer'image(reg_no) &
                        " bit=" & integer'image(bit_pos) &
                        " cycle=" & integer'image(fault_cycle)
                        severity warning;

                end if;

            else

                passed := passed + 1;

                if detected then
                    masked := masked + 1;
                end if;

            end if;

        end procedure run_trial;

    begin

        for core_no in 0 to 2 loop

            for cycle in 1 to 24 loop

                if FULL_CAMPAIGN or
                   cycle = 2 or cycle = 3 or
                   cycle = 4 or cycle = 13 or
                   cycle = 17 or cycle = 22 then

                    for target in 0 to 4 loop

                        for reg_no in 0 to 31 loop

                            if (target /= 1 and reg_no = 0) or
                               (target = 1 and reg_no /= 0 and
                                (FULL_CAMPAIGN or
                                 reg_no = 1 or reg_no = 2 or
                                 reg_no = 3 or reg_no = 4 or
                                 reg_no = 12 or reg_no = 31)) then

                                for bit_pos in 0 to 31 loop

                                    if (target /= 4 or bit_pos <= 14) and
                                       (FULL_CAMPAIGN or target = 4 or
                                        bit_pos = 0 or bit_pos = 1 or
                                        bit_pos = 7 or bit_pos = 15 or
                                        bit_pos = 31) then

                                        run_trial(
                                            core_no,
                                            target,
                                            reg_no,
                                            bit_pos,
                                            cycle
                                        );

                                    end if;

                                end loop;

                            end if;

                        end loop;

                    end loop;

                end if;

            end loop;

        end loop;

        report "================================";
        report "FAULT INJECTION CAMPAIGN RESULTS";
        report "================================";

        report "Total injected faults: " &
               integer'image(total);

        report "Passed experiments: " &
               integer'image(passed);

        report "Failed experiments: " &
               integer'image(failed);

        report "Activated faults: " &
               integer'image(activated);

        report "Masked activated faults: " &
               integer'image(masked);

        report "Non-activated faults: " &
               integer'image(total - activated);

        report "System success rate: " &
               real'image(100.0 * real(passed) /
                          real(total)) & "%";

        if activated > 0 then

            report "Activated fault masking rate: " &
                   real'image(100.0 * real(masked) /
                              real(activated)) & "%";

        end if;

        report "================================";

        fin <= true;

        assert failed = 0
            report "FAULT CAMPAIGN FAILED"
            severity failure;

        report "FAULT CAMPAIGN PASSED";

        wait;

    end process;

end architecture sim;
