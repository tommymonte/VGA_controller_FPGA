library ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;
 
ENTITY VGA_controller_image_filter IS 
PORT ( CLOCK_50 : IN STD_LOGIC;
       KEY : IN STD_LOGIC_VECTOR (3 DOWNTO 0);
       VGA_HS : OUT STD_LOGIC;
       VGA_VS : OUT STD_LOGIC;
       VGA_CLK : OUT STD_LOGIC;
       VGA_R,VGA_G,VGA_B : OUT STD_LOGIC_VECTOR (7 DOWNTO 0);
       VGA_BLANK_N,VGA_SYNC_N : OUT STD_LOGIC);
END VGA_controller_image_filter;

ARCHITECTURE behavior OF VGA_controller_image_filter IS 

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
--  SIGNAL MEMORIES  
SIGNAL mem_pos : STD_LOGIC_VECTOR (14 DOWNTO 0) ;  --memory address counter 
SIGNAL q_r, q_b, q_g : STD_LOGIC_VECTOR (7 DOWNTO 0);  --memory output
SIGNAL rden : STD_LOGIC ;                --READ ENABLE OF THE MEMORY
-- SIGNAL FILTER
SIGNAL up_filter : STD_LOGIC; 
SIGNAL down_filter : STD_LOGIC; 
SIGNAL flag, tmp_r, tmp_g, tmp_b : UNSIGNED (7 DOWNTO 0);
SIGNAL Q_up, Q_down :  STD_LOGIC;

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


-- MEMORY COMPONENT (RED)
COMPONENT img_rom_r IS 
    PORT
        (
            aclr		: IN STD_LOGIC  := '0';
            address		: IN STD_LOGIC_VECTOR (14 DOWNTO 0);
            clock		: IN STD_LOGIC  := '1';
            rden		: IN STD_LOGIC  := '1';
            q		: OUT STD_LOGIC_VECTOR (7 DOWNTO 0)
        );
END COMPONENT; 


-- MEMORY COMPONENT (GREEN)
COMPONENT img_rom_g IS 
    PORT
        (
            aclr		: IN STD_LOGIC  := '0';
            address		: IN STD_LOGIC_VECTOR (14 DOWNTO 0);
            clock		: IN STD_LOGIC  := '1';
            rden		: IN STD_LOGIC  := '1';
            q		: OUT STD_LOGIC_VECTOR (7 DOWNTO 0)
        );
END COMPONENT; 


-- MEMORY COMPONENT (BLUE)
COMPONENT img_rom_b IS 
    PORT
        (
            aclr		: IN STD_LOGIC  := '0';
            address		: IN STD_LOGIC_VECTOR (14 DOWNTO 0);
            clock		: IN STD_LOGIC  := '1';
            rden		: IN STD_LOGIC  := '1';
            q		: OUT STD_LOGIC_VECTOR (7 DOWNTO 0)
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
        flag <= (OTHERS => '0');

    ELSIF ((up_filter /= Q_up) AND  (Q_up = '1') ) THEN                   -- KEY(2) HAS PRIORITY OVER KEY(3)
        flag <= flag + "00000001";
    ELSIF ((down_filter /= Q_down) AND  (Q_down = '1') ) THEN
        flag <= flag - "00000001";
    ELSE 
        flag <= flag;
    END IF;
END PROCESS;

display : PROCESS (outclk_0, RSTn)
BEGIN 
    IF (RSTn = '0') THEN
        VGA_R <= (OTHERS => '0');
        VGA_G <= (OTHERS => '0');
        VGA_B <= (OTHERS => '0');
        rden <= '0';
        mem_pos <= (OTHERS => '0');
        


    ELSIF (outclk_0 ' EVENT AND outclk_0 ='1') THEN


        IF ((Q_H >= h_s + h_bp) AND (Q_H < h_s + h_bp + 176 ) AND ((Q_V >= v_s + v_bp) AND (Q_V < v_s + v_bp + 144 ))) THEN



                   --MEMORY
                IF (mem_pos = "110001011111111") THEN         -- FROM 0 TO 25343 (176*144)
                    mem_pos <= (OTHERS => '0'); 
                    rden <= '0' ;    
                ELSE 

                    rden <= '1';

                    tmp_r <= (UNSIGNED(q_r)) - flag;
                    tmp_g <= (UNSIGNED(q_g)) - flag;
                    tmp_b <= (UNSIGNED(q_b)) - flag;  
                    
                    VGA_R <= STD_LOGIC_VECTOR(tmp_r); 
                    VGA_G <= STD_LOGIC_VECTOR(tmp_g);
                    VGA_B <= STD_LOGIC_VECTOR(tmp_b);                
                 
                    mem_pos <= STD_LOGIC_VECTOR (UNSIGNED(mem_pos) + 1) ;
                END IF; 

        ELSE 
              rden <= '0';
	          VGA_R <= (OTHERS => '0');
              VGA_G <= (OTHERS => '0');
              VGA_B <= (OTHERS => '0');        
        END IF;
    END IF;
END PROCESS;

-- PLL 
pll: mypll PORT MAP (refclk => CLOCK_50, rst => not_RSTn, outclk_0 => outclk_0, outclk_1 => VGA_CLK, locked => locked);


-- PIPELINE REG
hff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => H_SYNC, ENABLE =>'1', Q => VGA_HS);
vff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => V_SYNC, ENABLE =>'1', Q => VGA_VS);

-- MEMORIES 
memR: img_rom_r PORT MAP (aclr => not_RSTn, address=>mem_pos, clock => outclk_0 ,rden => rden, q => q_r);
memG: img_rom_g PORT MAP (aclr => not_RSTn, address=>mem_pos, clock => outclk_0 ,rden => rden, q => q_g);
memB: img_rom_b PORT MAP (aclr => not_RSTn, address=>mem_pos, clock => outclk_0 ,rden => rden, q => q_b);

-- FILTER

UP_ff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => up_filter , ENABLE => '1' , Q => Q_up);
DOWN_ff: D_FF PORT MAP (CLOCK => outclk_0, RSTn => RSTn, D => down_filter , ENABLE => '1' , Q => Q_down);
END behavior;
