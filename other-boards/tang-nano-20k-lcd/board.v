// Not in the book: the board of chapter 23, with its picture
// on one of Sipeed's LCDs instead of the HDMI socket: the 4.3-inch one
// (480 x 272, lcd.v) or the 7-inch one (800 x 480, lcd7.v). The
// computer, its clock, the serial link, the keyboard, the buttons and the
// LEDs are those of chapter 23, unchanged. Only the end changes: lcd.v takes
// the place of raster.v, display.v, the encoders and the serializers.
//
// On the Tang Nano 20K, the LCD and the HDMI socket share pins 33 to 40
// (Sipeed's example for the LCD). Unplug the HDMI cable while this circuit
// runs: the screen at the other end would load those pins. And pin 42, the
// keyboard's wire, is also the lowest wire of the panel's red: we leave it to
// the keyboard, and the panel reads it as a red that is 1/31 brighter.
module top (
    input  wire       clk,          // the board's 27 MHz clock
    input  wire       btn1,
    input  wire       btn2,
    input  wire       uart_rx,      // the serial link, from the Mac...
    output wire       uart_tx,      // ...and to the Mac
    input  wire       keyboard_rx,  // from the keyboard's module
    output wire [5:0] led,
    output wire       lcd_clk,      // the panel: its pixel clock...
    output wire       lcd_de,       // ...1 while a pixel of the picture comes...
    output wire [4:1] lcd_r,        // ...and the colors (red 0 is pin 42, the keyboard's)
    output wire [5:0] lcd_g,
    output wire [4:0] lcd_b
);
    // The clocks, from chapter 5. Only the 25.2 MHz one is used now.
    wire pixel_clk;
    wire fast_clk;
    wire locked;

    pll clocks (
        .clk       (clk),
        .pixel_clk (pixel_clk),
        .fast_clk  (fast_clk),
        .locked    (locked)
    );

    parameter PERIOD = 2;

    wire step;

    timer #(.PERIOD(PERIOD)) step_timer (
        .clk   (pixel_clk),
        .pulse (step)
    );

    reg reset   = 0;
    reg pressed = 0;
    reg line    = 1;
    reg keys    = 1;

    always @(posedge pixel_clk) begin
        reset   <= btn1;
        pressed <= btn2;
        line    <= uart_rx;
        keys    <= keyboard_rx;
    end

    wire [5:0]  leds;
    wire [12:0] bitmap_address;
    wire [7:0]  bitmap_byte;
    wire [9:0]  colors_address;
    wire [7:0]  colors_byte;

    computer our_computer (
        .clk            (pixel_clk),
        .reset          (reset),
        .step           (step),
        .irq            (1'b0),
        .nmi            (pressed),
        .leds           (leds),
        .address        (),
        .data_in        (),
        .data_out       (),
        .write          (),
        .bitmap_address (bitmap_address),
        .bitmap_byte    (bitmap_byte),
        .colors_address (colors_address),
        .colors_byte    (colors_byte),
        .rx             (line),
        .tx             (uart_tx),
        .keyboard       (keys)
    );

    assign led = ~leds;

    // Which panel: 4 for the 4.3-inch one, 7 for the 7-inch one. And the
    // picture, stretched to WIDTH x HEIGHT of the panel's pixels (see lcd.v
    // and lcd7.v). The build script can change all three.
    parameter PANEL  = 4;
    parameter WIDTH  = 480;
    parameter HEIGHT = 272;

    generate
        if (PANEL == 7) begin : seven_inches
            lcd7 #(.WIDTH(WIDTH), .HEIGHT(HEIGHT)) panel (
                .clk            (pixel_clk),
                .bitmap_address (bitmap_address),
                .bitmap_byte    (bitmap_byte),
                .colors_address (colors_address),
                .colors_byte    (colors_byte),
                .lcd_clk        (lcd_clk),
                .lcd_de         (lcd_de),
                .lcd_r          (lcd_r),
                .lcd_g          (lcd_g),
                .lcd_b          (lcd_b)
            );
        end else begin : four_inches
            lcd #(.WIDTH(WIDTH), .HEIGHT(HEIGHT)) panel (
                .clk            (pixel_clk),
                .bitmap_address (bitmap_address),
                .bitmap_byte    (bitmap_byte),
                .colors_address (colors_address),
                .colors_byte    (colors_byte),
                .lcd_clk        (lcd_clk),
                .lcd_de         (lcd_de),
                .lcd_r          (lcd_r),
                .lcd_g          (lcd_g),
                .lcd_b          (lcd_b)
            );
        end
    endgenerate
endmodule
