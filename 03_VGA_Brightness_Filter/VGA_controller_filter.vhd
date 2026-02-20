library ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;
 
ENTITY VGA_controller_filter IS 
PORT ( CLOCK_50 : IN STD_LOGIC;
       KEY : IN STD_LOGIC_VECTOR (3 DOWNTO 0);
       VGA_HS : OUT STD_LOGIC;
       VGA_VS : OUT STD_LOGIC;
       VGA_CLK : OUT STD_LOGIC;
       VGA_R,VGA_G,VGA_B : OUT STD_LOGIC_VECTOR (7 DOWNTO 0);
       VGA_BLANK_N,VGA_SYNC_N : OUT STD_LOGIC);
END VGA_controller_filter;

ARCHITECTURE behavior OF VGA_controller_filter IS 

-- SIGNAL DECLARATION
SIGNAL Q_H : INTEGER; -- OUTPUT OF THE HORIZONTAL COUNTER
SIGNAL Q_V : INTEGER; -- OUTPUT OF THE VERTICAL COUNTER
SIGNAL not_RSTn : STD_LOGIC; -- NOT-RESET IN PLL INPUT
SIGNAL RSTn : STD_LOGIC; -- OUTPUT RESET OF PLL AFTER AND
SIGNAL outclk_0 : STD_LOGIC; -- CONTROLLER CLOCK 
-- SIGNAL outclock_1 : STD_LOGIC; -- VGA CLOCK
SIGNAL H_SYNC : STD_LOGIC; -- FF PIPE INPUT
SIGNAL V_SYNC : STD_LOGIC;-- FF PIPE INPUT
SIGNAL locked : STD_LOGIC; -- OUT PLL 

-- SIGNAL FILTER
SIGNAL up_filter : STD_LOGIC; 
SIGNAL down_filter : STD_LOGIC; 
SIGNAL flag : INTEGER;  
SIGNAL all_1 : STD_LOGIC_VECTOR (7 DOWNTO 0);   -- TO ACTIVATE THE WANTED COLOR 


-- CONSTANT
CONSTANT h_s : INTEGER := 96;  -- HORIZONTAL SYNC PULSE
CONSTANT h_bp : INTEGER := 48; -- HORIZONTAL BACK PORCH
CONSTANT h_fp : INTEGER := 16; -- HORIZONTAL FRONT PORCH
CONSTANT h_d : INTEGER := 640; -- HORIZONTAL DISPLAY 
CONSTANT h_tot : INTEGER := 800; -- HORIZONTAL TOTAL PIXEL

CONSTANT v_s : INTEGER := 2;  -- VERTICAL SYNC PULSE
CONSTANT v_bp : INTEGER := 33; -- VERTICAL BACK PORCH
CONSTANT v_fp : INTEGER := 10; -- VERTICAL FRONT PORCH
CONSTANT v_d : INTEGER := 480; -- VERTICAL DISPLAY 
CONSTANT v_tot : INTEGER := 525; -- VERTCIAL TOTAL LINE


-- D-FF COMPONENT
COMPONENT D_FF IS
PORT(
    CLOCK: IN STD_LOGIC;
    RSTn : IN STD_LOGIC;
    D : IN STD_LOGIC;
    ENABLE : IN STD_LOGIC;
    Q : BUFFER STD_LOGIC
);
END COMPONENT ;

-- PLL COMPONENT
COMPONENT mypll IS
	port (
		refclk   : in  std_logic := '0'; --  refclk.clk
		rst      : in  std_logic := '0'; --   reset.reset
		outclk_0 : out std_logic;        -- outclk0.clk
		outclk_1 : out std_logic;        -- outclk1.clk
		locked   : out std_logic         --  locked.export
	);
END COMPONENT;

BEGIN 

not_RSTn <= NOT(KEY(0)); 
RSTn <= locked AND KEY(0); -- INTERNAL RESET 
VGA_BLANK_N <= '1' ;
VGA_SYNC_N <= '1'; 

-- FILTER 

up_filter <= KEY(2);
down_filter <= KEY(3);
all_1 <= "11111111";



hz_cnt : PROCESS (outclk_0,RSTn)
BEGIN 
IF (RSTn = '0') THEN
    Q_H <=0;
ELSIF (outclk_0 ' EVENT AND outclk_0 ='1') THEN
        IF (Q_H = h_tot-1) THEN 
            Q_H <=0;
        ELSE 
            Q_H <= Q_H + 1;
        END IF;
END IF;
END PROCESS;


vt_cnt : PROCESS (outclk_0,RSTn)
BEGIN 
IF (RSTn = '0') THEN
    Q_V <=0;
ELSIF (outclk_0 ' EVENT AND outclk_0 ='1' AND Q_H = h_tot-1) THEN
        IF (Q_V = v_tot-1) THEN 
            Q_V <=0;
        ELSE 
            Q_V <= Q_V + 1;
        END IF;
END IF;
END PROCESS;

hsync_gen : PROCESS(Q_H)
BEGIN 
IF (Q_H < h_s) THEN
    H_SYNC <= '0';
ELSE 
    H_SYNC <= '1';
END IF;
END PROCESS;

vsync_gen : PROCESS(Q_V)
BEGIN 
IF (Q_V < v_s) THEN
    V_SYNC <= '0';
ELSE 
    V_SYNC <= '1';
END IF;
END PROCESS;


flag_cnt : PROCESS(up_filter, down_filter , RSTn)
BEGIN 
    IF (RSTn = '0') THEN
        flag <= 0;
    ELSIF ((up_filter ' EVENT AND up_filter ='1') OR (down_filter ' EVENT AND down_filter ='1')) THEN
            IF (up_filter = '1') THEN                                                                 -- KEY(2) HAS PRIORITY OVER KEY(3)
                flag <= flag + 1;
            ELSIF (down_filter = '1' AND flag > 0) THEN 
                flag <= flag - 1;
            ELSE
                flag <= flag;
            END IF;
    END IF;
END PROCESS;


display : PROCESS (outclk_0, RSTn)
BEGIN 
    IF (RSTn = '0') THEN
        VGA_R <= (OTHERS => '0');
        VGA_G <= (OTHERS => '0');
        VGA_B <= (OTHERS => '0');
    ELSIF (outclk_0 ' EVENT AND outclk_0 ='1') THEN

        IF((Q_V < v_s + v_bp) OR (Q_V >= v_s + v_bp + v_d AND Q_V < v_tot-1)) THEN    -- V_ BORDER
            VGA_R <= (OTHERS => '0');
            VGA_G <= (OTHERS => '0');
            VGA_B <= (OTHERS => '0');
        ELSE 
            IF ((Q_H < h_s + h_bp) OR (Q_H >= h_s + h_bp + h_d AND Q_H < h_tot-1)) THEN    -- H_ BORDER
                VGA_R <= (OTHERS => '0');
                VGA_G <= (OTHERS => '0');
                VGA_B <= (OTHERS => '0');
            ELSIF ((Q_H < h_s + h_bp + 320) AND (Q_V < v_s + v_bp + 240)) THEN    			-- RED
                    VGA_R <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
                    VGA_G <= (OTHERS => '0');
                    VGA_B <= (OTHERS => '0');

            ELSIF ((Q_H >= h_s + h_bp + 320) AND (Q_V < v_s + v_bp + 240)) THEN    			-- GREEN 
                    VGA_R <= (OTHERS => '0');
                    VGA_G <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
                    VGA_B <= (OTHERS => '0');
            ELSIF ((Q_H < h_s + h_bp + 320) AND (Q_V >= v_s + v_bp + 240)) THEN    			-- BLUE
                    VGA_R <= (OTHERS => '0');
                    VGA_G <= (OTHERS => '0');
                    VGA_B <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
            ELSE                                                                  			-- WHITE
                    VGA_R <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
                    VGA_G <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
                    VGA_B <= STD_LOGIC_VECTOR(TO_UNSIGNED(TO_INTEGER(UNSIGNED(all_1)) + flag, 8));
            END IF;
        END IF;
    END IF;
END PROCESS;

-- PLL 
pll: mypll PORT MAP (refclk => CLOCK_50, rst => not_RSTn, outclk_0 => outclk_0, outclk_1 => VGA_CLK, locked => locked);

-- PIPELINE REG
hff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => H_SYNC, ENABLE =>'1', Q => VGA_HS);
vff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => V_SYNC, ENABLE =>'1', Q => VGA_VS);



END behavior;

