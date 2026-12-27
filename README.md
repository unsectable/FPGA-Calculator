# 8-Bit Calculator

A Verilog-based calculator implemented on the DE10 FPGA board. The calculator performs eight arithmetic and logical operations on two signed 8-bit numbers. It uses switches for input, push buttons for control, and six seven-segment displays for output.

## Features

- Two 8-bit signed inputs (-128 to 127).
- Binary input through eight switches.
- Eight arithmetic and logical operations.
- 16-bit signed calculation results.
- One-hot operation selection.
- Six seven-segment displays.
- Finite State Machine (FSM) for user interface control.

## Hardware

The calculator uses the following DE10 board components:

- SW0–SW7: Enter numbers and select operations.
- BTN0: Store Number A.
- BTN1: Store Number B.
- BTN2: Enter operation selection and confirm calculations.
- HEX0–HEX5: Display numbers, operations, and results.
- LEDs: Provide additional visual feedback.

The board's 50 MHz clock is used for the sequential logic.

## Number Entry

Numbers are entered directly in binary using the eight switches.

1. Set the switches to the desired 8-bit value.
2. Press BTN0 to store Number A.
3. Change the switches to the second value.
4. Press BTN1 to store Number B.

Once stored, changing the switches does not affect either number.

Both inputs are sign-extended to 16 bits internally to accommodate larger calculation results.

## Supported Operations

The calculator supports eight operations, each selected using one switch:

1. Addition (SW0): A + B
2. Subtraction (SW1): A - B
3. Multiplication (SW2): A × B
4. Division (SW3): A ÷ B
5. Square (SW4): A²
6. AND (SW5): Bitwise AND of A and B
7. OR (SW6): Bitwise OR of A and B
8. Complement (SW7): Bitwise NOT of A

All operations produce a 16-bit signed result.

The 16-bit result is large enough to accommodate all possible calculations. The largest square is (-128)² = 16,384, while the smallest multiplication result is -128 × 127 = -16,256.

### Arithmetic Implementation

All arithmetic operations are implemented using combinational logic.

- Addition uses a 16-bit ripple-carry adder built from sixteen 1-bit full adders.
- Subtraction adds the two's complement of B to A.
- Multiplication uses shifted partial products that are added together.
- Division uses a 16-step unsigned long division algorithm, with the quotient sign adjusted based on the input signs.

The logical operations operate directly on the 16-bit inputs.

## Operation Selection

After storing both numbers:

1. Press BTN2 to enter operation selection mode.
2. Select an operation using the switches.
3. Check the selected operation on the displays.
4. Press BTN2 again to perform the calculation and display the result.

An operation is only selected when exactly one switch is HIGH. If no switches or multiple switches are HIGH, the previously selected operation remains selected.

## Seven-Segment Displays

The six displays are used to show the stored numbers, selected operation, and calculation result.

During operation selection, all six displays show the operation name:

- SW0: Add
- SW1: SUb
- SW2: MUL
- SW3: dIv
- SW4: Sqr
- SW5: And
- SW6: Or
- SW7: COMP

When displaying a number or result:

- HEX5 identifies the number or operation.
- HEX0–HEX4 display the value in signed decimal.
- HEX5 shows A or b when displaying the stored inputs.
- HEX5 shows a symbol representing the selected operation when displaying the result.

Some operation symbols are approximated because of the limitations of seven-segment displays.

The binary result is converted to decimal using the Double Dabble algorithm. Leading zeros are blanked, and negative numbers are displayed with a minus sign.

For negative five-digit results, such as -16256, there is not enough room to display all digits and the minus sign simultaneously. HEX4 alternates between the minus sign and the most significant digit approximately three times per second.

## Finite State Machine (FSM)

An FSM controls the calculator's user interface and determines how it responds to button presses.

The calculator has four states:

- **Show A:** Displays Number A. This is the initial state.
- **Show B:** Displays Number B.
- **Pick Operation:** Allows the user to select an operation using the switches.
- **Show Result:** Displays the calculation result and its operation symbol.

State transitions:

- BTN0 stores Number A and moves to Show A, regardless of the current state.
- BTN1 stores Number B and moves to Show B, regardless of the current state.
- BTN2 in Show A, Show B, or Show Result moves to Pick Operation.
- BTN2 in Pick Operation confirms the operation and moves to Show Result.

The FSM allows the same button to perform different functions depending on the current state.

## Implementation

The calculator is written in Verilog and runs on the DE10 FPGA board.

The design uses both combinational and sequential logic.

**Combinational logic:**
- Arithmetic circuits.
- Logical operations.
- One-hot result multiplexer.
- Binary-to-decimal conversion.
- Seven-segment display decoding.

**Sequential logic:**
- FSM state.
- Stored input numbers.
- Selected operation.
- Counter for the blinking minus sign.

All eight operations are calculated continuously using combinational logic. A one-hot multiplexer selects which result is displayed.
