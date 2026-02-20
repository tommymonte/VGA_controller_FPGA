LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

ENTITY  tb_VGA_controller_image_filter IS
END  tb_VGA_controller_image_filter;

ARCHITECTURE mytest OF  tb_VGA_controller_image_filter IS 

COMPONENT VGA_controller_image_filter IS	
    PORT ( CLOCK_50 : IN STD_LOGIC;
       KEY : IN STD_LOGIC_VECTOR (3 DOWNTO 0);
       VGA_HS : OUT STD_LOGIC;
       VGA_VS : OUT STD_LOGIC;
       VGA_CLK : OUT STD_LOGIC;
       VGA_R,VGA_G,VGA_B : OUT STD_LOGIC_VECTOR (7 DOWNTO 0);
       VGA_BLANK_N,VGA_SYNC_N : OUT STD_LOGIC);
END COMPONENT;

SIGNAL CLOCK_tb, KEY0_tb, KEY1_tb, KEY2_tb , KEY3_tb : STD_LOGIC;
SIGNAL VGA_CLK_tb : STD_LOGIC; 
SIGNAL VGA_VS_tb, VGA_HS_tb: STD_LOGIC;  
SIGNAL VGA_BLANK_N_tb,VGA_SYNC_N_tb : STD_LOGIC;
SIGNAL VGA_R_tb, VGA_G_tb, VGA_B_tb : STD_LOGIC_VECTOR (7 DOWNTO 0);

BEGIN 

KEY1_tb <= '0';  -- BUTTON NOT USED 

PROCESS -- CLK generation process
        BEGIN
            IF(CLOCK_tb = 'U') then     -- uninitialized
                CLOCK_tb <= '0';
            ELSE
                CLOCK_tb <= not(CLOCK_tb);
            END IF;
            WAIT FOR 10 ns;    -- THE FULL PERIOD IS 20, THE CLOCK CHANGES EACH 10 nS
    END PROCESS;

PROCESS-- RSTn process
	BEGIN 
		KEY0_tb <= '0';
		WAIT FOR 5 ns;
		KEY0_tb <= '1';
		WAIT;
END PROCESS;

PROCESS-- filter 
	BEGIN 
	KEY2_tb <= '0';
        KEY3_tb <= '0';
	WAIT FOR 100 ns;
	KEY2_tb <= '1';
	WAIT FOR 15 ns;
        KEY2_tb <= '0';
        WAIT FOR 1 us;
        KEY2_tb <= '1';
        WAIT FOR 200 ns;
        KEY3_tb <= '1';
        WAIT FOR 500 ns;
        KEY2_tb <= '0';
        KEY3_tb <= '0';
        WAIT FOR 15 ns;
        KEY3_tb <= '1';
        WAIT FOR 100 ns;
	KEY2_tb <= '1';
	KEY3_tb <= '0';
	WAIT FOR 15 ns;
        KEY2_tb <= '0';
        WAIT FOR 100 ns;
	KEY2_tb <= '1';
	WAIT FOR 15 ns;
        KEY2_tb <= '0';
        WAIT FOR 100 ns;
	KEY2_tb <= '1';
	WAIT FOR 15 ns;
        KEY2_tb <= '0';
        WAIT;
END PROCESS;

uut : VGA_controller_image_filter PORT MAP(CLOCK_50 => CLOCK_tb, KEY(0) => KEY0_tb, KEY(1) => KEY1_tb, KEY(2) => KEY2_tb, KEY(3) => KEY3_tb, VGA_HS => VGA_HS_tb, VGA_VS => VGA_VS_tb, VGA_CLK => VGA_CLK_tb, VGA_R => VGA_R_tb, VGA_G => VGA_G_tb, VGA_B => VGA_B_tb, VGA_BLANK_N => VGA_BLANK_N_tb, VGA_SYNC_N  => VGA_SYNC_N_tb);


END mytest;

