// Not in the book: the picture of chapter 23 on Sipeed's small
// LCD for the Tang Nano 20K, 480 x 272 pixels, instead of the HDMI screen.
// The panel takes its pixels in parallel on the 40-pin connector: 5 wires of
// red, 6 of green, 5 of blue, a clock, and DE, at 1 while a pixel of the
// picture comes. No sync pulses: the panel finds where a line or a frame
// begins from DE alone. This is how Sipeed's example drives it
// (rgb_lcd/lcd_480_272 in sipeed/TangNano-20K-example), and its timing is
// used here.
//
// Everything ticks at 25.2 MHz, like the computer, and the panel gets one
// pixel every three ticks: 8.4 MHz, where Sipeed's example gives it 9.
//
// Our picture, 320 x 200, is stretched to WIDTH x HEIGHT pixels of the panel,
// in the middle, with the border around it if there is room. 480 x 272 fills
// the whole panel; 435 x 272 keeps the shape of the HDMI picture; 320 x 200
// shows it pixel for pixel. The panel has no pixel and a half: stretched by
// 1.5, the pixels of our picture are alternately two and one panel pixels
// wide.
module lcd (
    input  wire        clk,                 // 25.2 MHz
    output wire [12:0] bitmap_address,      // the byte of the picture we need...
    input  wire [7:0]  bitmap_byte,         // ...and that byte, one tick later
    output wire [9:0]  colors_address,      // the byte of the colors we need...
    input  wire [7:0]  colors_byte,         // ...and that byte, one tick later
    output wire        lcd_clk,             // the panel's pixel clock, 8.4 MHz
    output reg         lcd_de = 0,
    output reg  [4:1]  lcd_r  = 0,          // red 0 would be pin 42, the keyboard's: not driven
    output reg  [5:0]  lcd_g  = 0,
    output reg  [4:0]  lcd_b  = 0
);
    // The color of the border, as on the HDMI screen: 14, a light blue.
    parameter BORDER = 14;

    // How big our picture is on the panel: 320 to 480 across, 200 to 272 down.
    parameter WIDTH  = 480;
    parameter HEIGHT = 272;

    // A line and a frame of the panel, in its pixels, from Sipeed's example:
    // a wait, the 480 pixels of a line (or the 272 lines), then another wait.
    localparam H_BACK    = 30;
    localparam H_VISIBLE = 480;
    localparam H_TOTAL   = 560;
    localparam V_BACK    = 5;
    localparam V_VISIBLE = 272;
    localparam V_TOTAL   = 297;             // 8.4 MHz / (560 x 297): 50.5 frames a second

    // Where our picture begins on the panel.
    localparam LEFT = H_BACK + (H_VISIBLE - WIDTH) / 2;
    localparam TOP  = V_BACK + (V_VISIBLE - HEIGHT) / 2;

    // Three ticks for each pixel of the panel. On the tick of phase 0, x and y
    // move to the next pixel; on phase 1, the two memories answer; on phase 2,
    // the color goes out to the pins, where it stays for three ticks.
    reg [1:0] phase = 0;
    reg [9:0] x     = 0;                    // 0 to 559
    reg [8:0] y     = 0;                    // 0 to 296

    // The pixel of our picture that the panel's pixel x, y shows. Across, each
    // pixel of the panel moves 320/WIDTH of a pixel of ours: we add 320 to
    // `across_part`, and when it reaches WIDTH, we are on the next pixel of
    // ours. Down, the same with 200 and HEIGHT, once a line.
    reg [8:0] pixel_x     = 0;              // 0 to 319
    reg [9:0] across_part = 0;
    reg [7:0] pixel_y     = 0;              // 0 to 199
    reg [8:0] down_part   = 0;

    wire [9:0] across_next = across_part + 10'd320;
    wire [8:0] down_next   = down_part + 9'd200;

    always @(posedge clk) begin
        phase <= (phase == 2) ? 2'd0 : phase + 2'd1;
        if (phase == 0) begin
            if (x == H_TOTAL - 1) begin
                x <= 0;
                y <= (y == V_TOTAL - 1) ? 9'd0 : y + 9'd1;
            end else begin
                x <= x + 10'd1;
            end

            // Across: start again before the window, move inside it.
            if (x >= LEFT && x < LEFT + WIDTH - 1) begin
                if (across_next >= WIDTH) begin
                    across_part <= across_next - WIDTH;
                    pixel_x     <= pixel_x + 9'd1;
                end else begin
                    across_part <= across_next;
                end
            end else begin
                across_part <= 0;
                pixel_x     <= 0;
            end

            // Down: the same, at the end of each line.
            if (x == H_TOTAL - 1) begin
                if (y >= TOP && y < TOP + HEIGHT - 1) begin
                    if (down_next >= HEIGHT) begin
                        down_part <= down_next - HEIGHT;
                        pixel_y   <= pixel_y + 8'd1;
                    end else begin
                        down_part <= down_next;
                    end
                end else begin
                    down_part <= 0;
                    pixel_y   <= 0;
                end
            end
        end
    end

    wire visible   = (x >= H_BACK) & (x < H_BACK + H_VISIBLE) &
                     (y >= V_BACK) & (y < V_BACK + V_VISIBLE);
    wire in_window = (x >= LEFT) & (x < LEFT + WIDTH) &
                     (y >= TOP)  & (y < TOP + HEIGHT);

    wire [5:0] column = pixel_x[8:3];       // which cell across: 0 to 39
    wire [4:0] row    = pixel_y[7:3];       // which row of cells: 0 to 24

    // The same two addresses as in display.v.
    assign bitmap_address = pixel_y * 13'd40 + column;
    assign colors_address = row * 10'd40 + column;

    // x, y and the pixel of ours stay put for three ticks, so the bit of the
    // byte and the window need no delay: on phase 2 they still say where the
    // two bytes are from.
    wire       pixel  = bitmap_byte[7 - pixel_x[2:0]];
    wire [3:0] number = ~in_window ? BORDER :
                        pixel      ? colors_byte[7:4] : colors_byte[3:0];

    wire [23:0] color;
    palette sixteen_colors (
        .number (number),
        .color  (color)
    );

    // The panel has 5, 6 and 5 wires: the high bits of our 8, 8 and 8. Red has
    // only its top four here: the panel's lowest red wire is the keyboard's.
    always @(posedge clk) begin
        if (phase == 2) begin
            lcd_de <= visible;
            lcd_r  <= visible ? color[23:20] : 4'd0;
            lcd_g  <= visible ? color[15:10] : 6'd0;
            lcd_b  <= visible ? color[7:3]   : 5'd0;
        end
    end

    // The clock of the panel rises one tick after the color has gone out, and
    // falls a tick and a half later: on the falling edge of our clock, which
    // the second flip-flop listens to. Half the time up, half the time down,
    // and the color never changes near an edge, whichever the panel reads on.
    reg rise = 0;
    reg hold = 0;

    always @(posedge clk) begin
        rise <= (phase == 0);
    end

    always @(negedge clk) begin
        hold <= rise;
    end

    assign lcd_clk = rise | hold;
endmodule
