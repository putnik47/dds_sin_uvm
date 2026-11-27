class dds_sin_scrb extends uvm_scoreboard;                   // [UVM] class
    `uvm_component_utils(dds_sin_scrb)                       // [UVM] macro

    // freq_i is in units of 0.01 Hz, $time in ns: f[0.01 Hz] = 1e11 / period[ns]
    localparam real C1 = 1.0e11;
    real tol_perc = 0.25;              // allowed difference, % (12-bit phase, 20 ns timing resolution)

    int unsigned cur_freq;             // frequency the DUT is running at
    bit          have_freq;            // at least one frequency written
    realtime     last_t;               // time of the previous sin_v
    bit          have_last;            // last_t belongs to the current frequency
    int unsigned n_checks, n_errors;
    real         max_perc;

    extern function new(string name, uvm_component parent);
    extern function void build_phase(uvm_phase phase);      // [UVM] build phase
    extern function void report_phase(uvm_phase phase);     // [UVM] report phase

    uvm_analysis_imp #(dds_sin_seqi, dds_sin_scrb) dds_sin_aprt;
    extern function void write(dds_sin_seqi tx);
endclass

//-------------------------------------------------------------------------------------------------------------------------------
// IMPLEMENTATION
//-------------------------------------------------------------------------------------------------------------------------------
function dds_sin_scrb::new(string name, uvm_component parent);
    super.new(name, parent);
endfunction

function void dds_sin_scrb::build_phase(uvm_phase phase);
    dds_sin_aprt = new("dds_sin_aprt", this);
endfunction

// A period is measured between two sin_v pulses that both come after the last frequency write,
// so a period that spans a frequency change is never compared.
function void dds_sin_scrb::write(dds_sin_seqi tx);
    real period, freq_o, perc;
    if (tx.freq_we) begin
        cur_freq  = tx.freq_i;
        have_freq = 1;
        have_last = 0;
        return;
    end
    if (!tx.sin_v || !have_freq) return;
    if (have_last) begin
        period = $realtime - last_t;
        freq_o = C1 / period;
        perc   = (freq_o > cur_freq ? freq_o - cur_freq : cur_freq - freq_o) * 100.0 / cur_freq;
        n_checks++;
        if (perc > max_perc) max_perc = perc;
        if (perc > tol_perc) begin
            n_errors++;
            `uvm_error("FREQ", $sformatf("expected %0.2f Hz, measured %0.2f Hz (%0.3f %%)", cur_freq / 100.0, freq_o / 100.0, perc))
        end else
            `uvm_info("FREQ", $sformatf("expected %0.2f Hz, measured %0.2f Hz (%0.3f %%)", cur_freq / 100.0, freq_o / 100.0, perc), UVM_HIGH)
    end
    last_t    = $realtime;
    have_last = 1;
endfunction

function void dds_sin_scrb::report_phase(uvm_phase phase);
    if (n_checks == 0)
        `uvm_error("FREQ", "no output period was measured")
    else
        `uvm_info("FREQ", $sformatf("%0d periods checked, %0d errors, max difference %0.3f %%", n_checks, n_errors, max_perc), UVM_NONE)
endfunction
