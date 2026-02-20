LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY D_FF IS
    PORT(
        CLOCK: IN STD_LOGIC;
	    RSTn : IN STD_LOGIC;
	    D : IN STD_LOGIC;
        ENABLE : IN STD_LOGIC;
        Q : BUFFER STD_LOGIC
    );
END D_FF;

ARCHITECTURE beh OF D_FF IS

    BEGIN
        PROCESS(CLOCK, RSTn)
        BEGIN 

            IF (RSTn = '0') THEN               -- asynchronous reset active low
                 Q <= '0';
            ELSIF (CLOCK'EVENT AND CLOCK ='1') THEN -- risign clock edge
                IF (ENABLE ='1') THEN 
                    Q <= D;
                ELSE Q <= Q;
                END IF;
            END IF;
        END PROCESS;   


END beh;

