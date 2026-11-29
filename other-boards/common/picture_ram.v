// Not in the book: chapter 23's picture_ram.v with one attribute,
// no_rw_check, marked "Tang Nano 9K": the picture takes half the blocks of
// memory, on every board.
//
// Chapter 17: a memory of the picture. It is the ram from chapter 8 with a
// second door, for the display. The processor reads and writes through the
// first; the display reads through the second, at every tick of the pixel
// clock. The two doors are independent: each has its own address, and both
// can be used at the same tick. The blocks of memory of the chip have two
// doors of their own, and this is what they are for.
module picture_ram (
    input  wire        clk,
    // The processor's door.
    input  wire [12:0] address,         // which byte
    input  wire        write,           // 1: store data_in there at the next tick
    input  wire [7:0]  data_in,
    output reg  [7:0]  data_out,        // the byte that was there, one tick later
    // The display's door: it only reads.
    input  wire [12:0] display_address,
    output reg  [7:0]  display_data     // that byte, one tick later
);
    // How many bytes: an address of 13 bits reaches 8,191.
    parameter WORDS = 8192;

    // Nothing fills this memory: the processor does. In the simulator a
    // cell that nobody has written is unknown, x; in the chip it starts at zero.
    // Tang Nano 9K: no_rw_check tells Yosys not to care what is read at the
    // very tick the same byte is written. The processor never uses that byte,
    // and the display would show it for one frame only. Without it, Yosys
    // builds each memory twice, in twice as many blocks.
    (* no_rw_check *)
    reg [7:0] cells [0:WORDS - 1];

    always @(posedge clk) begin
        if (write) begin
            cells[address] <= data_in;
        end
        data_out     <= cells[address];
        display_data <= cells[display_address];
    end
endmodule
