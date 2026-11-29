// Not in the book: chapter 23's board.v on the Tang Nano 9K. The computer and
// its picture on the HDMI socket are chapter 23's; the changes are marked
// "Tang Nano 9K": its buttons read 0 when pressed, the RAM is 24 KB instead
// of 32 (the chip has 26 blocks of memory, the 20K 46), and the HDMI pairs go
// through ELVDS_OBUF. The pins are in board.cst: the serial link to the Mac on
// 17 and 18, the keyboard module's TXD on 25. Hold S1 to start again: it is
// the reset. S2 is NMI.
module top (
    input  wire       clk,          // the board's 27 MHz clock
    input  wire       btn1,
    input  wire       btn2,
    input  wire       uart_rx,      // chapter 19: the serial link, from the Mac...
    output wire       uart_tx,      // ...and to the Mac
    input  wire       keyboard_rx,  // chapter 21: from the keyboard's module
    output wire [5:0] led,
    output wire       tmds_clk_p,   // the four pairs of wires of the HDMI socket:
    output wire       tmds_clk_n,   // one for the pixel clock...
    output wire [2:0] tmds_d_p,     // ...and one for each color: blue, green, red
    output wire [2:0] tmds_d_n
);
    // The clocks, from chapter 5. Everything below ticks with pixel_clk.
    wire pixel_clk;
    wire fast_clk;
    wire locked;

    pll clocks (
        .clk       (clk),
        .pixel_clk (pixel_clk),
        .fast_clk  (fast_clk),
        .locked    (locked)
    );

    // How many ticks of the clock for one cycle of the processor. 2 is the
    // fastest the bus allows: 12.6 million cycles a second at 25.2 MHz.
    parameter PERIOD = 2;

    wire step;

    timer #(.PERIOD(PERIOD)) step_timer (
        .clk   (pixel_clk),
        .pulse (step)
    );

    // A button changes whenever a finger decides. One flip-flop makes it
    // change on a tick, like everything else in the circuit. S2 goes through
    // one too, to NMI. So does the wire from the Mac, which changes when the
    // Mac decides, and the wire from the keyboard's module; both rest at 1.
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

    // The computer, and the display's door into its picture.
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
        .irq            (1'b0),         // nothing asks for IRQ on this board
        .nmi            (pressed),
        .leds           (leds),
        // On the board nobody watches the bus.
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

    // On this board an LED lights up when its pin is LOW, so we invert them.
    assign led = ~leds;

    // The picture, from chapter 6: where the raster is, and which color goes
    // there. The display asks the computer for the two bytes.
    wire [9:0] x;
    wire [9:0] y;
    wire       hsync;
    wire       vsync;
    wire       visible;

    raster scan (
        .clk     (pixel_clk),
        .x       (x),
        .y       (y),
        .hsync   (hsync),
        .vsync   (vsync),
        .visible (visible)
    );

    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;
    wire       hsync_delayed;
    wire       vsync_delayed;
    wire       visible_delayed;

    display picture (
        .clk             (pixel_clk),
        .x               (x),
        .y               (y),
        .visible         (visible),
        .hsync           (hsync),
        .vsync           (vsync),
        .bitmap_address  (bitmap_address),
        .bitmap_byte     (bitmap_byte),
        .colors_address  (colors_address),
        .colors_byte     (colors_byte),
        .red             (red),
        .green           (green),
        .blue            (blue),
        .visible_delayed (visible_delayed),
        .hsync_delayed   (hsync_delayed),
        .vsync_delayed   (vsync_delayed)
    );

    // From here to the end: screen.v from chapter 6. Three encoders, one for
    // each color, three serializers, and four pairs of pins.
    wire [9:0] blue_code;
    wire [9:0] green_code;
    wire [9:0] red_code;

    tmds blue_encoder (
        .clk     (pixel_clk),
        .data    (blue),
        .control ({vsync_delayed, hsync_delayed}),
        .visible (visible_delayed),
        .code    (blue_code)
    );

    tmds green_encoder (
        .clk     (pixel_clk),
        .data    (green),
        .control (2'b00),
        .visible (visible_delayed),
        .code    (green_code)
    );

    tmds red_encoder (
        .clk     (pixel_clk),
        .data    (red),
        .control (2'b00),
        .visible (visible_delayed),
        .code    (red_code)
    );

    wire [2:0] serial;

    serializer blue_serializer (
        .pixel_clk (pixel_clk),
        .fast_clk  (fast_clk),
        .reset     (~locked),
        .code      (blue_code),
        .serial    (serial[0])
    );

    serializer green_serializer (
        .pixel_clk (pixel_clk),
        .fast_clk  (fast_clk),
        .reset     (~locked),
        .code      (green_code),
        .serial    (serial[1])
    );

    serializer red_serializer (
        .pixel_clk (pixel_clk),
        .fast_clk  (fast_clk),
        .reset     (~locked),
        .code      (red_code),
        .serial    (serial[2])
    );

    ELVDS_OBUF blue_pair  (.I(serial[0]), .O(tmds_d_p[0]), .OB(tmds_d_n[0]));
    ELVDS_OBUF green_pair (.I(serial[1]), .O(tmds_d_p[1]), .OB(tmds_d_n[1]));
    ELVDS_OBUF red_pair   (.I(serial[2]), .O(tmds_d_p[2]), .OB(tmds_d_n[2]));
    ELVDS_OBUF clock_pair (.I(pixel_clk), .O(tmds_clk_p),  .OB(tmds_clk_n));
endmodule
