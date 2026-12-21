
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tmr_top is
    port (
        clk         : in std_logic;
        rst         : in std_logic;
        step_en     : in std_logic := '1';

        fi_en_a     : in std_logic := '0';
        fi_target_a : in std_logic_vector(2 downto 0) := "000";
        fi_index_a  : in std_logic_vector(4 downto 0) := "00000";
        fi_mask_a   : in std_logic_vector(31 downto 0) := x"00000000";

        fi_en_b     : in std_logic := '0';
        fi_target_b : in std_logic_vector(2 downto 0) := "000";
        fi_index_b  : in std_logic_vector(4 downto 0) := "00000";
        fi_mask_b   : in std_logic_vector(31 downto 0) := x"00000000";

        fi_en_c     : in std_logic := '0';
        fi_target_c : in std_logic_vector(2 downto 0) := "000";
        fi_index_c  : in std_logic_vector(4 downto 0) := "00000";
        fi_mask_c   : in std_logic_vector(31 downto 0) := x"00000000";

        pc          : out std_logic_vector(31 downto 0);
        pc_next     : out std_logic_vector(31 downto 0);
        dmem_addr   : out std_logic_vector(31 downto 0);
        dmem_wdata  : out std_logic_vector(31 downto 0);
        dmem_we     : out std_logic;
        wb_rd       : out std_logic_vector(4 downto 0);
        wb_data     : out std_logic_vector(31 downto 0);
        wb_we       : out std_logic;

        core_disagree : out std_logic;

        instruction_out : out std_logic_vector(31 downto 0);
        mem_data_out    : out std_logic_vector(31 downto 0);

        wb_data_a_out, wb_data_b_out, wb_data_c_out :
            out std_logic_vector(31 downto 0);

        alu_a_out, alu_b_out, alu_c_out :
            out std_logic_vector(31 downto 0);

        pc_a_out, pc_b_out, pc_c_out :
            out std_logic_vector(31 downto 0)
    );
end entity tmr_top;

architecture structural of tmr_top is

    signal instr, dmem_rdata : std_logic_vector(31 downto 0);

    signal pc_a, pc_b, pc_c, pc_v :
        std_logic_vector(31 downto 0);

    signal pc_next_a, pc_next_b, pc_next_c, pc_next_v :
        std_logic_vector(31 downto 0);

    signal dmem_addr_a, dmem_addr_b, dmem_addr_c, dmem_addr_v :
        std_logic_vector(31 downto 0);

    signal dmem_wdata_a, dmem_wdata_b, dmem_wdata_c, dmem_wdata_v :
        std_logic_vector(31 downto 0);

    signal dmem_we_a, dmem_we_b, dmem_we_c, dmem_we_v :
        std_logic;

    signal wb_rd_a, wb_rd_b, wb_rd_c, wb_rd_v :
        std_logic_vector(4 downto 0);

    signal wb_data_a, wb_data_b, wb_data_c, wb_data_v :
        std_logic_vector(31 downto 0);

    signal wb_we_a, wb_we_b, wb_we_c, wb_we_v :
        std_logic;

    signal raw_a, raw_b, raw_c :
        std_logic_vector(166 downto 0);

    signal pc_feedback_a, pc_feedback_b, pc_feedback_c :
        std_logic_vector(31 downto 0);

    signal wb_commit, mem_commit : std_logic;
    signal fi_active_a, fi_active_b, fi_active_c : std_logic;

    attribute DONT_TOUCH : string;

    attribute DONT_TOUCH of u_core_a : label is "TRUE";
    attribute DONT_TOUCH of u_core_b : label is "TRUE";
    attribute DONT_TOUCH of u_core_c : label is "TRUE";

    attribute DONT_TOUCH of u_vote_pc : label is "TRUE";
    attribute DONT_TOUCH of u_vote_pc_next : label is "TRUE";
    attribute DONT_TOUCH of u_vote_dmem_addr : label is "TRUE";
    attribute DONT_TOUCH of u_vote_dmem_wdata : label is "TRUE";
    attribute DONT_TOUCH of u_vote_dmem_we : label is "TRUE";
    attribute DONT_TOUCH of u_vote_wb_rd : label is "TRUE";
    attribute DONT_TOUCH of u_vote_wb_data : label is "TRUE";
    attribute DONT_TOUCH of u_vote_wb_we : label is "TRUE";

begin

    wb_commit <= wb_we_v and step_en;
    mem_commit <= dmem_we_v and step_en;

    pc_feedback_a <= pc_next_v when step_en = '1' else pc_a;
    pc_feedback_b <= pc_next_v when step_en = '1' else pc_b;
    pc_feedback_c <= pc_next_v when step_en = '1' else pc_c;

    fi_active_a <= fi_en_a when step_en = '1' or
        (fi_target_a /= "000" and fi_target_a /= "001")
        else '0';

    fi_active_b <= fi_en_b when step_en = '1' or
        (fi_target_b /= "000" and fi_target_b /= "001")
        else '0';

    fi_active_c <= fi_en_c when step_en = '1' or
        (fi_target_c /= "000" and fi_target_c /= "001")
        else '0';

    u_core_a : entity work.core
        port map (
            clk => clk,
            rst => rst,
            instr => instr,
            dmem_rdata => dmem_rdata,

            vote_pc_next => pc_feedback_a,
            vote_wb_rd => wb_rd_v,
            vote_wb_data => wb_data_v,
            vote_wb_we => wb_commit,

            fi_en => fi_active_a,
            fi_target => fi_target_a,
            fi_index => fi_index_a,
            fi_mask => fi_mask_a,

            pc => pc_a,
            pc_next => pc_next_a,
            dmem_addr => dmem_addr_a,
            dmem_wdata => dmem_wdata_a,
            dmem_we => dmem_we_a,
            wb_rd => wb_rd_a,
            wb_data => wb_data_a,
            wb_we => wb_we_a
        );

    u_core_b : entity work.core
        port map (
            clk => clk,
            rst => rst,
            instr => instr,
            dmem_rdata => dmem_rdata,

            vote_pc_next => pc_feedback_b,
            vote_wb_rd => wb_rd_v,
            vote_wb_data => wb_data_v,
            vote_wb_we => wb_commit,

            fi_en => fi_active_b,
            fi_target => fi_target_b,
            fi_index => fi_index_b,
            fi_mask => fi_mask_b,

            pc => pc_b,
            pc_next => pc_next_b,
            dmem_addr => dmem_addr_b,
            dmem_wdata => dmem_wdata_b,
            dmem_we => dmem_we_b,
            wb_rd => wb_rd_b,
            wb_data => wb_data_b,
            wb_we => wb_we_b
        );

    u_core_c : entity work.core
        port map (
            clk => clk,
            rst => rst,
            instr => instr,
            dmem_rdata => dmem_rdata,

            vote_pc_next => pc_feedback_c,
            vote_wb_rd => wb_rd_v,
            vote_wb_data => wb_data_v,
            vote_wb_we => wb_commit,

            fi_en => fi_active_c,
            fi_target => fi_target_c,
            fi_index => fi_index_c,
            fi_mask => fi_mask_c,

            pc => pc_c,
            pc_next => pc_next_c,
            dmem_addr => dmem_addr_c,
            dmem_wdata => dmem_wdata_c,
            dmem_we => dmem_we_c,
            wb_rd => wb_rd_c,
            wb_data => wb_data_c,
            wb_we => wb_we_c
        );

    u_vote_pc : entity work.voter
        generic map (WIDTH => 32)
        port map (
            a => pc_a,
            b => pc_b,
            c => pc_c,
            y => pc_v
        );

    u_vote_pc_next : entity work.voter
        generic map (WIDTH => 32)
        port map (
            a => pc_next_a,
            b => pc_next_b,
            c => pc_next_c,
            y => pc_next_v
        );

    u_vote_dmem_addr : entity work.voter
        generic map (WIDTH => 32)
        port map (
            a => dmem_addr_a,
            b => dmem_addr_b,
            c => dmem_addr_c,
            y => dmem_addr_v
        );

    u_vote_dmem_wdata : entity work.voter
        generic map (WIDTH => 32)
        port map (
            a => dmem_wdata_a,
            b => dmem_wdata_b,
            c => dmem_wdata_c,
            y => dmem_wdata_v
        );

    u_vote_dmem_we : entity work.voter
        generic map (WIDTH => 1)
        port map (
            a(0) => dmem_we_a,
            b(0) => dmem_we_b,
            c(0) => dmem_we_c,
            y(0) => dmem_we_v
        );

    u_vote_wb_rd : entity work.voter
        generic map (WIDTH => 5)
        port map (
            a => wb_rd_a,
            b => wb_rd_b,
            c => wb_rd_c,
            y => wb_rd_v
        );

    u_vote_wb_data : entity work.voter
        generic map (WIDTH => 32)
        port map (
            a => wb_data_a,
            b => wb_data_b,
            c => wb_data_c,
            y => wb_data_v
        );

    u_vote_wb_we : entity work.voter
        generic map (WIDTH => 1)
        port map (
            a(0) => wb_we_a,
            b(0) => wb_we_b,
            c(0) => wb_we_c,
            y(0) => wb_we_v
        );

    u_imem : entity work.instruction_memory
        port map (
            addr => pc_v,
            instr => instr
        );

    u_dmem : entity work.data_memory
    port map (
        clk => clk,
        rst => rst,
        we => mem_commit,
        addr => dmem_addr_v,
        wdata => dmem_wdata_v,
        rdata => dmem_rdata
    );

    pc         <= pc_v;
    pc_next    <= pc_next_v;
    dmem_addr  <= dmem_addr_v;
    dmem_wdata <= dmem_wdata_v;
    dmem_we    <= dmem_we_v;
    wb_rd      <= wb_rd_v;
    wb_data    <= wb_data_v;
    wb_we      <= wb_we_v;

    raw_a <= pc_a & pc_next_a & dmem_addr_a &
             dmem_wdata_a & dmem_we_a &
             wb_rd_a & wb_data_a & wb_we_a;

    raw_b <= pc_b & pc_next_b & dmem_addr_b &
             dmem_wdata_b & dmem_we_b &
             wb_rd_b & wb_data_b & wb_we_b;

    raw_c <= pc_c & pc_next_c & dmem_addr_c &
             dmem_wdata_c & dmem_we_c &
             wb_rd_c & wb_data_c & wb_we_c;

    core_disagree <= '1' when raw_a /= raw_b or
                              raw_a /= raw_c
                     else '0';

    instruction_out <= instr;
    mem_data_out <= dmem_rdata;

    wb_data_a_out <= wb_data_a;
    wb_data_b_out <= wb_data_b;
    wb_data_c_out <= wb_data_c;

    alu_a_out <= dmem_addr_a;
    alu_b_out <= dmem_addr_b;
    alu_c_out <= dmem_addr_c;

    pc_a_out <= pc_a;
    pc_b_out <= pc_b;
    pc_c_out <= pc_c;

end architecture structural;
