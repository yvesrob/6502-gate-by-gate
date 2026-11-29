// Not in the book: the board of chapter 23 on the Tang Nano
// 9K (../tang-nano-9k/board.v: buttons that read 0 when pressed, 24 KB of RAM),
// with its picture on Sipeed's 7-inch LCD (800 x 480, lcd7.v) instead of the
// HDMI socket. The computer, its clock, the serial link, the keyboard, the
// buttons and the LEDs are unchanged. Only the end changes: lcd7.v takes the
// place of raster.v, display.v, the encoders and the serializers.
//
// The LCD and the HDMI socket share pins 68 to 75: unplug the HDMI cable
// while this circuit runs. On this board the keyboard's wire is pin 25, and
// the panel has all five wires of its red.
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
    output wire       lcd_hs,       // ...the two sync pulses...
    output wire       lcd_vs,
    output wire [4:0] lcd_r,        // ...and the colors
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
        reset   <= ~btn1;   // Tang Nano 9K: a button reads 0 when pressed
        pressed <= ~btn2;
        line    <= uart_rx;
        keys    <= keyboard_rx;
    end

    wire [5:0]  leds;
    wire [12:0] bitmap_address;
    wire [7:0]  bitmap_byte;
    wire [9:0]  colors_address;
    wire [7:0]  colors_byte;

    // Tang Nano 9K: 24 KB of RAM, $0000-$5FFF, instead of 32.
    computer #(.RAM_BYTES(24576)) our_computer (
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

    // Our picture on the panel, WIDTH x HEIGHT of its pixels (see lcd7.v):
    // 640 x 400 by default, as the HDMI screen shows it, between two black bars.
    parameter WIDTH  = 640;
    parameter HEIGHT = 400;

    lcd7 #(.WIDTH(WIDTH), .HEIGHT(HEIGHT)) panel (
        .clk            (pixel_clk),
        .bitmap_address (bitmap_address),
        .bitmap_byte    (bitmap_byte),
        .colors_address (colors_address),
        .colors_byte    (colors_byte),
        .lcd_clk        (lcd_clk),
        .lcd_de         (lcd_de),
        .lcd_hs         (lcd_hs),
        .lcd_vs         (lcd_vs),
        .lcd_r0         (lcd_r[0]),
        .lcd_r          (lcd_r[4:1]),
        .lcd_g          (lcd_g),
        .lcd_b          (lcd_b)
    );
endmodule
