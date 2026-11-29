// Not in the book: the picture of chapter 23 on Sipeed's
// 7-inch LCD, 800 x 480 pixels, on the same 40-pin connector as the 4.3-inch
// one (lcd.v), with the same wires. The panel is bigger and wants its pixels
// faster: Sipeed's example for it (rgb_lcd/lcd_800_400 in
// sipeed/TangNano-20K-example) gives them at 33 MHz. Here the panel gets one
// pixel at each tick of our 25.2 MHz clock, as the HDMI screen does, and the
// memories are read as display.v reads them.
//
// Our picture, 320 x 200, is stretched to WIDTH x HEIGHT pixels of the panel,
// in the middle. At 640 x 400, each pixel of ours is 2 x 2 pixels of the
// panel, and the panel shows what the HDMI screen shows, 640 x 480 with the
// border above and below, between two black bars of 80 pixels. 800 x 480
// fills the panel, with letters a little uneven.
module lcd7 (
    input  wire        clk,                 // 25.2 MHz
    output wire [12:0] bitmap_address,      // the byte of the picture we need...
    input  wire [7:0]  bitmap_byte,         // ...and that byte, one tick later
    output wire [9:0]  colors_address,      // the byte of the colors we need...
    input  wire [7:0]  colors_byte,         // ...and that byte, one tick later
    output wire        lcd_clk,             // the panel's pixel clock, 25.2 MHz
    output reg         lcd_de = 0,
    output reg         lcd_hs = 1,          // sync pulses, for a board that wires them (the 9K)
    output reg         lcd_vs = 1,
    output reg         lcd_r0 = 0,          // the lowest red wire: on the 20K it is pin 42, the keyboard's
    output reg  [4:1]  lcd_r  = 0,
    output reg  [5:0]  lcd_g  = 0,
    output reg  [4:0]  lcd_b  = 0
);
    // The color of the border, as on the HDMI screen: 14, a light blue.
    parameter BORDER = 14;

    // How big our picture is on the panel: 320 to 800 across, 200 to 480 down.
    parameter WIDTH  = 640;
    parameter HEIGHT = 400;

    // A line and a frame of the panel, in its pixels: a wait, the 800 pixels
    // of a line (or the 480 lines), then another wait. The panel only looks
    // at DE; the waits are short, for 25.2 MHz is slow for it.
    localparam H_BACK    = 46;
    localparam H_VISIBLE = 800;
    localparam H_TOTAL   = 900;
    localparam V_BACK    = 23;
    localparam V_VISIBLE = 480;
    localparam V_TOTAL   = 525;             // 25.2 MHz / (900 x 525): 53 frames a second

    // Where our picture begins on the panel.
    localparam LEFT = H_BACK + (H_VISIBLE - WIDTH) / 2;
    localparam TOP  = V_BACK + (V_VISIBLE - HEIGHT) / 2;

    reg [9:0] x = 0;                        // 0 to 899
    reg [9:0] y = 0;                        // 0 to 524

    // The pixel of our picture that the panel's pixel x, y shows, counted as
    // in lcd.v: across, 320 added to `across_part` at each pixel of the
    // panel, and the next pixel of ours when it reaches WIDTH; down, the same
    // with 200 and HEIGHT, once a line.
    reg [8:0]  pixel_x     = 0;             // 0 to 319
    reg [10:0] across_part = 0;
    reg [7:0]  pixel_y     = 0;             // 0 to 199
    reg [9:0]  down_part   = 0;

    wire [10:0] across_next = across_part + 11'd320;
    wire [9:0]  down_next   = down_part + 10'd200;

    always @(posedge clk) begin
        if (x == H_TOTAL - 1) begin
            x <= 0;
            y <= (y == V_TOTAL - 1) ? 10'd0 : y + 10'd1;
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

    wire visible   = (x >= H_BACK) & (x < H_BACK + H_VISIBLE) &
                     (y >= V_BACK) & (y < V_BACK + V_VISIBLE);
    wire columns   = (x >= LEFT) & (x < LEFT + WIDTH);  // under or over our picture
    wire in_window = columns & (y >= TOP) & (y < TOP + HEIGHT);

    wire [5:0] column = pixel_x[8:3];       // which cell across: 0 to 39
    wire [4:0] row    = pixel_y[7:3];       // which row of cells: 0 to 24

    // The same two addresses as in display.v.
    assign bitmap_address = pixel_y * 13'd40 + column;
    assign colors_address = row * 10'd40 + column;

    // The two bytes come one tick later, when x has moved on: what we need
    // to know of this pixel waits one tick with them, as in display.v.
    reg [2:0] bit_delayed       = 0;
    reg       visible_delayed   = 0;
    reg       columns_delayed   = 0;
    reg       in_window_delayed = 0;
    reg       hs_delayed        = 1;
    reg       vs_delayed        = 1;

    always @(posedge clk) begin
        bit_delayed       <= pixel_x[2:0];
        visible_delayed   <= visible;
        columns_delayed   <= columns;
        in_window_delayed <= in_window;
        hs_delayed        <= ~(x < 10'd20);  // low for 20 pixels at the start of a line
        vs_delayed        <= ~(y < 10'd3);   // low for 3 lines at the start of a frame
    end

    wire       pixel  = bitmap_byte[7 - bit_delayed];
    wire [3:0] number = ~in_window_delayed ? BORDER :
                        pixel              ? colors_byte[7:4] : colors_byte[3:0];

    wire [23:0] color;
    palette sixteen_colors (
        .number (number),
        .color  (color)
    );

    // The panel has 5, 6 and 5 wires: the high bits of our 8, 8 and 8 (on the
    // 20K, red has only its top four). Beside our picture's columns, the bars
    // are black.
    wire lit = visible_delayed & columns_delayed;

    // The panel reads DE and does not need the sync pulses; they come at the
    // places its waits are counted from (46 pixels, 23 lines), in case one does.
    always @(posedge clk) begin
        lcd_de <= visible_delayed;
        lcd_hs <= hs_delayed;
        lcd_vs <= vs_delayed;
        lcd_r0 <= lit ? color[19] : 1'b0;
        lcd_r  <= lit ? color[23:20] : 4'd0;
        lcd_g  <= lit ? color[15:10] : 6'd0;
        lcd_b  <= lit ? color[7:3]   : 5'd0;
    end

    // The panel's clock: a copy of ours, made by two flip-flops. `up` turns
    // over at each rising edge, `down` follows it at each falling edge; the
    // two differ from a rising edge to the next falling edge. The colors
    // change at the rising edge, and the panel reads them at the falling one,
    // as in Sipeed's example, where the clock goes straight to the pin.
    reg up   = 0;
    reg down = 0;

    always @(posedge clk) begin
        up <= ~up;
    end

    always @(negedge clk) begin
        down <= up;
    end

    assign lcd_clk = up ^ down;
endmodule
