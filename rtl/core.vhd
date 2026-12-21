----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/11/2026 04:02:47 PM
-- Design Name: 
-- Module Name: core - Behavioral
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

entity core is
    port (
        clk          : in std_logic;
        rst          : in std_logic;

        instr        : in std_logic_vector(31 downto 0);
        dmem_rdata   : in std_logic_vector(31 downto 0);

        vote_pc_next : in std_logic_vector(31 downto 0);
        vote_wb_rd   : in std_logic_vector(4 downto 0);
        vote_wb_data : in std_logic_vector(31 downto 0);
        vote_wb_we   : in std_logic;

        fi_en        : in std_logic := '0';
        fi_target    : in std_logic_vector(2 downto 0) := "000";
        fi_index     : in std_logic_vector(4 downto 0) := "00000";
        fi_mask      : in std_logic_vector(31 downto 0) := x"00000000";

        pc           : out std_logic_vector(31 downto 0);
        pc_next      : out std_logic_vector(31 downto 0);
        dmem_addr    : out std_logic_vector(31 downto 0);
        dmem_wdata   : out std_logic_vector(31 downto 0);
        dmem_we      : out std_logic;
        wb_rd        : out std_logic_vector(4 downto 0);
        wb_data      : out std_logic_vector(31 downto 0);
        wb_we        : out std_logic
    );
end entity core;

architecture structural of core is

    signal fi_pc_en, fi_reg_en : std_logic;
    signal pc_i, pc_plus4, pc_target : std_logic_vector(31 downto 0);
    signal imm, rs1_data, rs2_data   : std_logic_vector(31 downto 0);
    signal alu_b, alu_result         : std_logic_vector(31 downto 0);
    signal alu_src, branch, jal, jalr : std_logic;
    signal taken                     : std_logic;
    signal alu_ctrl, wb_sel, imm_sel : std_logic_vector(2 downto 0);

    signal instr_fault : std_logic_vector(31 downto 0);
    signal alu_raw     : std_logic_vector(31 downto 0);

    signal ctrl_raw, ctrl_fault : std_logic_vector(14 downto 0);

begin

    fi_pc_en <= '1' when fi_en = '1' and fi_target = "000"
            else '0';

    fi_reg_en <= '1' when fi_en = '1' and fi_target = "001"
             else '0';
             
    instr_fault <= instr xor fi_mask
        when fi_en = '1' and fi_target = "010"
        else instr;

    alu_result <= alu_raw xor fi_mask
        when fi_en = '1' and fi_target = "011"
        else alu_raw;

    ctrl_fault <= ctrl_raw xor fi_mask(14 downto 0)
        when fi_en = '1' and fi_target = "100"
        else ctrl_raw;

    wb_we    <= ctrl_fault(0);
    dmem_we  <= ctrl_fault(1);
    alu_src  <= ctrl_fault(2);
    branch   <= ctrl_fault(3);
    jal      <= ctrl_fault(4);
    jalr     <= ctrl_fault(5);
    alu_ctrl <= ctrl_fault(8 downto 6);
    wb_sel   <= ctrl_fault(11 downto 9);
    imm_sel  <= ctrl_fault(14 downto 12);

    u_pc : entity work.pc_register
    port map (
        clk => clk,
        rst => rst,
        pc_next => vote_pc_next,
        pc => pc_i,
        fi_en => fi_pc_en,
        fi_mask => fi_mask
    );

    u_pc4 : entity work.adder
        port map (
            a => pc_i,
            b => x"00000004",
            sum => pc_plus4
        );

    u_target : entity work.adder
        port map (
            a => pc_i,
            b => imm,
            sum => pc_target
        );

    u_ctrl : entity work.control_unit
        port map (
            opcode => instr_fault(6 downto 0),
            funct3 => instr_fault(14 downto 12),
            funct7_5 => instr_fault(30),

            reg_write => ctrl_raw(0),
            mem_write => ctrl_raw(1),
            alu_src => ctrl_raw(2),
            branch => ctrl_raw(3),
            jal => ctrl_raw(4),
            jalr => ctrl_raw(5),
            alu_ctrl => ctrl_raw(8 downto 6),
            wb_sel => ctrl_raw(11 downto 9),
            imm_sel => ctrl_raw(14 downto 12)
        );

    u_regs : entity work.register_file
    port map (
        clk => clk,
        rst => rst,
        we => vote_wb_we,
        wa => vote_wb_rd,
        wd => vote_wb_data,
        ra1 => instr_fault(19 downto 15),
        ra2 => instr_fault(24 downto 20),
        rd1 => rs1_data,
        rd2 => rs2_data,

        fi_en => fi_reg_en,
        fi_index => fi_index,
        fi_mask => fi_mask
    );

    u_imm : entity work.imm_gen
        port map (
            instr => instr_fault,
            imm_sel => imm_sel,
            imm => imm
        );

    u_alu_mux : entity work.alu_src_mux
        port map (
            rs2_data => rs2_data,
            imm => imm,
            alu_src => alu_src,
            alu_b => alu_b
        );

    u_alu : entity work.alu
        port map (
            a => rs1_data,
            b => alu_b,
            alu_ctrl => alu_ctrl,
            result => alu_raw
        );

    u_branch : entity work.branch_comparator
        port map (
            rs1_data => rs1_data,
            rs2_data => rs2_data,
            funct3 => instr_fault(14 downto 12),
            branch => branch,
            eq => open,
            lt => open,
            taken => taken
        );

    u_next_pc : entity work.next_pc_mux
        port map (
            pc_plus4 => pc_plus4,
            pc_target => pc_target,
            alu_result => alu_result,
            jal => jal,
            jalr => jalr,
            taken => taken,
            pc_next => pc_next
        );

    u_wb : entity work.wb_mux
        port map (
            alu_result => alu_result,
            mem_rdata => dmem_rdata,
            pc_plus4 => pc_plus4,
            imm_u => imm,
            pc_target => pc_target,
            wb_sel => wb_sel,
            wb_data => wb_data
        );

    pc         <= pc_i;
    dmem_addr  <= alu_result;
    dmem_wdata <= rs2_data;
    wb_rd      <= instr_fault(11 downto 7);

end architecture structural;
