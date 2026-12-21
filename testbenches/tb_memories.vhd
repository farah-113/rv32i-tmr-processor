
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.rv32i_pkg.all;

entity tb_memories is
end entity tb_memories;

architecture sim of tb_memories is

    signal clk, we : std_logic := '0';
    signal fin : boolean := false;

    signal iaddr, instr, daddr, wdata, rdata :
        std_logic_vector(31 downto 0) := (others => '0');

    type tROM is array (0 to 255) of std_logic_vector(31 downto 0);

    constant EXPECTED_ROM : tROM := (
        0  => x"00500093",
        1  => x"00700113",
        2  => x"002081B3",
        3  => x"40208233",
        4  => x"0020F2B3",
        5  => x"0020E333",
        6  => x"0020C3B3",
        7  => x"00122433",
        8  => x"00317493",
        9  => x"0080E513",
        10 => x"00209593",
        11 => x"00125613",
        12 => x"00302023",
        13 => x"00002683",
        14 => x"12345737",
        15 => x"00001797",
        16 => x"00D18463",
        17 => x"00100F93",
        18 => x"00209463",
        19 => x"00200F93",
        20 => x"00124463",
        21 => x"00300F93",
        22 => x"0080086F",
        23 => x"00400F93",
        24 => x"06D00893",
        25 => x"00088967",
        26 => x"00500F93",
        27 => x"00C02223",
        28 => x"01F02423",
        29 => x"0000006F",
        others => NOP_INSTR
    );

begin

    u_rom : entity work.instruction_memory
        port map (
            addr => iaddr,
            instr => instr
        );

    u_ram : entity work.data_memory
        port map (
            clk => clk,
            we => we,
            addr => daddr,
            wdata => wdata,
            rdata => rdata
        );

    clk <= not clk after 5 ns when not fin else '0';

    process

        variable errors, checks : natural := 0;

        procedure check(
            got, expected : std_logic_vector(31 downto 0);
            msg : string
        ) is
        begin
            checks := checks + 1;

            if got /= expected then
                errors := errors + 1;

                report msg & ": got " & to_hstring(got) &
                    " expected " & to_hstring(expected)
                    severity error;
            end if;
        end procedure;

        function byte_addr(w : natural)
            return std_logic_vector is
        begin
            return std_logic_vector(to_unsigned(4 * w, 32));
        end function;

        procedure write_word(
            w : natural;
            d : std_logic_vector(31 downto 0)
        ) is
        begin
            daddr <= byte_addr(w);
            wdata <= d;
            we <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            we <= '0';
        end procedure;

    begin

        for i in 0 to 255 loop
            iaddr <= byte_addr(i);
            wait for 1 ns;

            check(instr, EXPECTED_ROM(i),
                  "ROM word " & integer'image(i));
        end loop;

        iaddr <= std_logic_vector(unsigned(byte_addr(3)) + 3);
        wait for 1 ns;

        check(instr, EXPECTED_ROM(3),
              "ROM ignores address bits [1:0]");

        for i in 0 to 255 loop
            daddr <= byte_addr(i);
            wait for 1 ns;

            check(rdata, x"00000000",
                  "RAM word " & integer'image(i) & " at start-up");
        end loop;

        for i in 0 to 255 loop
            write_word(i, std_logic_vector(
                to_unsigned(i * 7919 + 1, 32)));
        end loop;

        for i in 0 to 255 loop
            daddr <= byte_addr(i);
            wait for 1 ns;

            check(rdata, std_logic_vector(
                to_unsigned(i * 7919 + 1, 32)),
                "RAM word " & integer'image(i));
        end loop;

        daddr <= byte_addr(10);
        wdata <= x"FFFFFFFF";
        we <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        check(rdata, std_logic_vector(
            to_unsigned(10 * 7919 + 1, 32)),
            "write with we = 0");

        wait until falling_edge(clk);

        daddr <= byte_addr(20);
        wdata <= x"A5A5A5A5";
        we <= '1';

        wait for 1 ns;

        check(rdata, std_logic_vector(
            to_unsigned(20 * 7919 + 1, 32)),
            "old value before the edge");

        wait until rising_edge(clk);
        wait for 1 ns;

        we <= '0';

        check(rdata, x"A5A5A5A5",
              "new value after the edge");

        daddr <= std_logic_vector(unsigned(byte_addr(20)) + 2);
        wait for 1 ns;

        check(rdata, x"A5A5A5A5",
              "RAM ignores address bits [1:0]");

        if errors = 0 then
            report "tb_memories: PASSED (" &
                integer'image(checks) & " checks)"
                severity note;
        else
            report "tb_memories: FAILED (" &
                integer'image(errors) & " errors)"
                severity failure;
        end if;

        fin <= true;
        wait;

    end process;

end architecture sim;
