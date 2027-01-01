// SPDX-License-Identifier: Apache-2.0
package gpio_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
    longint unsigned sample_cycle,dropped_before;
    longint unsigned rise_at[$],fall_at[$];
    time captured_at,finished_at;
    longint unsigned answer_cycle,start_cycle,end_cycle,blocked_cycles;
    logic [31:0] reserved[$],enabled[$],mismatch[$];
    int unsigned phase_ticks[$],phase_stable[$];
    logic [31:0] phase_wait_mask[$],phase_wait_value[$],phase_wait_edges[$];
    bit phase_wait_latch[$];
    int unsigned phase_pin_stable[$];
    int unsigned phase_elapsed[$],phase_streak[$];
    logic [31:0] phase_wait_diff[$];
    logic [31:0] phase_mask[$],phase_data[$],phase_check[$],phase_expect[$];
    logic [31:0] phase_mismatch[$],phase_enabled[$];
    longint unsigned phase_start[$];
    typedef enum {CAPTURED,DRIVEN,EXPIRED,OVERFLOW,NO_POLICY,INVALID_MASK,INVALID_PHASE,PHASE_TIMEOUT} outcome_t;
    outcome_t outcome;
    logic [31:0] rose[$],fell[$],unknown_seen[$],qualified[$];
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface gpio_responder_if #(parameter int N=32) (
  input logic clk,rst_n,
  inout wire [N-1:0] pads
);
  timeunit 1ns; timeprecision 1ps;
  import gpio_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  bit flush_on_reset=0;
  int unsigned reset_epoch=0;
  bit ticket_mode=0;
  event answer_available;
  packet issued[longint unsigned],answers[longint unsigned];
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit [N-1:0] pull_up,pull_down,open_drain,trigger_mask,trigger_value;
  bit [N-1:0] keeper_enable;
  logic [N-1:0] keeper_last='x;
  logic [N-1:0] value='0,oe='0;
  bit [N-1:0] rise_mask,fall_mask;
  int unsigned stable_clocks=1;
  bit independent_pins,require_all_edges,continuous_capture;
  bit [N-1:0] vector_mask,coherent_groups[$];
  function automatic bit [N-1:0] vector_group();
    bit [N-1:0] group;
    group='0;
    if(coherent_groups.size()) begin
      foreach(coherent_groups[i]) group|=coherent_groups[i];
      return group;
    end
    group=vector_mask|rise_mask|fall_mask|trigger_mask;
    return group?group:'1;
  endfunction
  int unsigned rise_ticks[N],fall_ticks[N];
  typedef gpio_filter_pkg::pin_filter #(N) filter_t;
  function automatic filter_t make_filter();
    filter_t f;
    f=new(pads);
    f.rise_ticks=rise_ticks; f.fall_ticks=fall_ticks;
    if(coherent_groups.size()) begin
      bit [N-1:0] union_mask;
      if(!continuous_capture)
        $fatal(1,"GPIO coherent groups require continuous capture");
      union_mask='0;
      foreach(coherent_groups[i]) begin
        if(!coherent_groups[i] || (union_mask & coherent_groups[i]))
          $fatal(1,"GPIO coherent groups must be nonempty and disjoint");
        union_mask|=coherent_groups[i];
      end
      if(!independent_pins && ((vector_mask|rise_mask|fall_mask|trigger_mask) & ~union_mask))
        $fatal(1,"GPIO coherent groups omit configured pins");
      f.configure_groups(coherent_groups,independent_pins?~union_mask:'0);
    end
    return f;
  endfunction

  function automatic void sample_bank(input filter_t f,input logic [N-1:0] raw);
    if(continuous_capture && coherent_groups.size()) f.sample_groups(raw,stable_clocks);
    else if(!continuous_capture || independent_pins) f.sample(raw,stable_clocks);
    else f.sample_vector(raw,stable_clocks,vector_group());
  endfunction
  function automatic packet pin_record(input filter_t f,input bit [N-1:0] up,down);
    packet q;
    q=new(); q.count=N;
    for(int k=0;k<N;k+=32) begin
      q.data.push_back(f.accepted>>k); q.side.push_back((up|down)>>k);
      q.rose.push_back(up>>k); q.fell.push_back(down>>k);
      q.unknown_seen.push_back(f.unknown_seen>>k);
      q.qualified.push_back(f.qualified>>k);
    end
    return q;
  endfunction
  task automatic pin_trigger(output packet q);
    filter_t f;
    bit [N-1:0] up,down;
    f=make_filter();
    forever begin
      @(posedge clk);
      f.sample(pads,stable_clocks);
      up|=f.rose & rise_mask; down|=f.fell & fall_mask;
      if((f.qualified & trigger_mask)!=trigger_mask ||
         (f.accepted & trigger_mask)!==(trigger_value & trigger_mask)) continue;
      if(require_all_edges && (up!=rise_mask || down!=fall_mask)) continue;
      if((rise_mask|fall_mask) && !(up|down)) continue;
      if(!(rise_mask|fall_mask|trigger_mask) && !(&f.qualified)) continue;
      q=pin_record(f,up,down); return;
    end
  endtask
  initial if(N<=0) $fatal(1,"Pad count");
  for(genvar i=0;i<N;i++) begin : pad
    assign pads[i]=oe[i]?value[i]:1'bz;
    assign (weak1,weak0) pads[i]=pull_up[i]?1'b1:1'bz;
    assign (weak1,weak0) pads[i]=pull_down[i]?1'b0:1'bz;
    assign (weak1,weak0) pads[i]=(rst_n===1'b1 && keeper_enable[i] &&
      !pull_up[i] && !pull_down[i] && !$isunknown(keeper_last[i])) ? keeper_last[i] : 1'bz;
    always @(pads[i] or rst_n or keeper_enable[i]) begin
      if(rst_n!==1'b1 || !keeper_enable[i]) keeper_last[i]<=1'bx;
      else if(!$isunknown(pads[i])) keeper_last[i]<=pads[i];
    end
  end

  task automatic idle();
    oe=0; value=0;
  endtask

  // Optional capture pipeline. Only the consumer drives pads.
  bit include_driven_pins,repeat_levels;
  bit parallel_replies;
  int unsigned max_active,peak_active;
  longint unsigned invalid_masks,invalid_phases,phase_timeouts;
  int unsigned capture_capacity=64,reply_timeout=0,edge_history_cycles=0;
  longint unsigned expired_edges=0;
  longint unsigned sample_cycle=0,dropped_events,expired_tickets,served_events;
  packet backlog[$];
  bit report_outcomes;
  mailbox #(packet) outcomes=new();
  longint unsigned skipped_events;
  function automatic void report_event(input packet q,input packet::outcome_t result);
    packet snapshot;
    if(!report_outcomes) return;
    snapshot=new q;
    snapshot.outcome=result; snapshot.finished_at=$time;
    snapshot.epoch=reset_epoch; snapshot.needs_reply=0;
    if(!outcomes.try_put(snapshot)) $fatal(1,"GPIO outcome publication failed");
  endfunction
  int unsigned peak_pending;
  function automatic int unsigned pending_count();
    return backlog.size();
  endfunction

  task automatic drive_reply(input packet r);
    if(has_phases(r)) begin
      packet q=new();
      serial_phases(q,r);
      return;
    end
    repeat(r.delay_cycles) @(posedge clk);
    @(negedge clk); value=0; oe=0;
    for(int k=0;k<N;k+=32) begin
      value|=N'(r.word(k/32))<<k; oe|=N'(r.strobe(k/32))<<k;
    end
    oe&=~(open_drain & value);
    repeat(r.count?r.count:1) @(posedge clk);
    @(negedge clk); oe=0;
  endtask

  task automatic respond();
    packet q,r;
    logic [N-1:0] previous,sample,edges;
    int unsigned stable;
    if(independent_pins) pin_trigger(q);
    else begin
      previous=pads; stable=0; edges=0;
      forever begin
        @(posedge clk); sample=pads;
        if(!stable) edges=(~previous & sample & rise_mask)|(previous & ~sample & fall_mask);
        if((sample & trigger_mask)!==(trigger_value & trigger_mask) ||
           ((rise_mask | fall_mask)!=0 && (|edges)!==1)) stable=0;
        else if(!stable || sample===previous) stable++;
        else stable=0;
        previous=sample;
        if(stable && stable>=stable_clocks) break;
      end
      q=new(); q.count=N;
      for(int k=0;k<N;k+=32) begin
        q.data.push_back(sample>>k); q.side.push_back(edges>>k);
      end
    end
    request_reply(q,r);
    if(has_phases(r)) serial_phases(q,r);
    else drive_reply(r);
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    if(coherent_groups.size() && !continuous_capture)
      $fatal(1,"GPIO coherent groups require continuous capture");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin
          if(continuous_capture) begin
            if(!capture_capacity) $fatal(1,"Continuous capture requires positive capacity");
            fork
              sample_events();
              begin if(parallel_replies) schedule_events(); else service_events(); end
            join
          end else forever respond();
        end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
      issued.delete(); answers.delete(); backlog.delete();
      sample_cycle=0; dropped_events=0; served_events=0; expired_edges=0;
      expired_tickets=0; peak_pending=0; skipped_events=0;
      peak_active=0; invalid_masks=0; invalid_phases=0; phase_timeouts=0;
      if(flush_on_reset) discard_queued();
    end
  endtask

  longint unsigned last_ticket=0;
  task automatic notify_request(input packet q,input bit reactive=0);
    packet snapshot;
    last_ticket++;
    q.ticket=last_ticket; q.epoch=reset_epoch;
    q.needs_reply=reactive;
    snapshot=new q;
    if(reactive) issued[q.ticket]=snapshot;
    requests.put(snapshot);
  endtask
  function automatic void discard_queued();
    packet old;
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end
    while(outcomes.try_get(old)) begin end

  endfunction

  // Accept only the actual published handle from this interface and epoch.
  function automatic bit reply_to(input packet request,response);
    packet snapshot;
    longint unsigned key;
    if(request==null || response==null || rst_n!==1 || !ticket_mode) return 0;
    key=request.ticket;
    if(!request.needs_reply || request.epoch!=reset_epoch || !issued.exists(key) ||
       issued[key]!=request || answers.exists(key)) return 0;
    snapshot=new response;
    answers[key]=snapshot;
    issued.delete(key);
    ->answer_available;

    return 1;
  endfunction

  task automatic request_reply(input packet q,output packet r);
    notify_request(q,ticket_mode);
    if(!ticket_mode) begin next_reply(r); return; end
    while(!answers.exists(q.ticket)) @answer_available;
    r=answers[q.ticket];
    answers.delete(q.ticket);
  endtask
task automatic sample_events();
    filter_t f;
    bit [N-1:0] up,down,excluded;
    longint unsigned rise_cycle[N],fall_cycle[N];
    bit level_latched;
    f=make_filter();
    forever begin
      logic [N-1:0] raw;
      bit levels_ok,has_edges;
      packet q;
      @(posedge clk);
      if(rst_n!==1) return;
      sample_cycle++;
      raw=pads;
      excluded=include_driven_pins?'0:oe;
      // Ignore self-drive and establish a fresh baseline on release.
      for(int i=0;i<N;i++) if(excluded[i]) raw[i]=1'bz;
      begin
        bit [N-1:0] prior_unknown;
        prior_unknown=f.unknown_seen;
        sample_bank(f,raw);
        f.unknown_seen=(f.unknown_seen & ~excluded) | (prior_unknown & excluded);
      end
      up|=f.rose & rise_mask; down|=f.fell & fall_mask;
      if(edge_history_cycles) begin
        for(int i=0;i<N;i++) begin
          if(f.rose[i] && rise_mask[i]) rise_cycle[i]=sample_cycle;
          if(f.fell[i] && fall_mask[i]) fall_cycle[i]=sample_cycle;
          if(up[i] && sample_cycle-rise_cycle[i]>=edge_history_cycles) begin
            up[i]=0; expired_edges++;
          end
          if(down[i] && sample_cycle-fall_cycle[i]>=edge_history_cycles) begin
            down[i]=0; expired_edges++;
          end
        end
      end
      has_edges=|(rise_mask|fall_mask);
      levels_ok=(f.qualified & trigger_mask)==trigger_mask &&
                (f.accepted & trigger_mask)===(trigger_value & trigger_mask);
      if(!has_edges && !trigger_mask)
        levels_ok=independent_pins?(&f.qualified):(f.qualified==vector_group());
      if(!independent_pins && !coherent_groups.size() && f.qualified!=vector_group()) levels_ok=0;
      if(!levels_ok) begin
        // A one-sample glitch must not rearm a persistent level trigger.
        if(|(f.qualified & trigger_mask & (f.accepted ^ trigger_value)) ||
           (!trigger_mask && !has_edges)) level_latched=0;
        continue;
      end
      if(has_edges) begin
        if(require_all_edges && (up!=rise_mask || down!=fall_mask)) continue;
        if(!(up|down)) continue;
      end else begin
        if(level_latched && !repeat_levels) continue;
        level_latched=1;
      end
      q=pin_record(f,up,down);
      q.sample_cycle=sample_cycle; q.captured_at=$time;
      if(edge_history_cycles && has_edges) begin
        for(int i=0;i<N;i++) begin
          q.rise_at.push_back(up[i]?rise_cycle[i]:'1);
          q.fall_at.push_back(down[i]?fall_cycle[i]:'1);
        end
      end
      q.dropped_before=dropped_events;
      up=0; down=0; f.unknown_seen=0;
      if(backlog.size()>=capture_capacity) begin
        dropped_events++; report_event(q,packet::OVERFLOW);
        continue;
      end
      notify_request(q,ticket_mode);
      backlog.push_back(q);
      if(backlog.size()>peak_pending) peak_pending=backlog.size();
    end
  endtask

  task automatic service_events();
    forever begin
      packet q,r;
      int unsigned waited;
      // Observe producer changes on the opposite edge. Keep the head
      // in the queue until the drive has finished or the ticket expires.
      while(!backlog.size()) @(negedge clk);
      q=backlog[0]; waited=0;
      if(q.needs_reply) begin
        while(!answers.exists(q.ticket) && (!reply_timeout || waited<reply_timeout)) begin
          @(negedge clk); waited++;
        end
        if(!answers.exists(q.ticket)) begin
          issued.delete(q.ticket); expired_tickets++;
          report_event(q,packet::EXPIRED);
          void'(backlog.pop_front());
          continue;
        end
        r=answers[q.ticket]; answers.delete(q.ticket);
      end else if(blocking_reply) replies.get(r);
      else if(!replies.try_get(r)) begin
        skipped_events++; report_event(q,packet::NO_POLICY);
        void'(backlog.pop_front());
        continue;
      end
      if(has_phases(r)) serial_phases(q,r);
      else begin drive_reply(r); served_events++; report_event(q,packet::DRIVEN); end
      void'(backlog.pop_front());
    end
  endtask
// One process owns the pad vector. Pin reservations include open-drain
  // releases, which must not be overwritten by another local response.
  typedef struct {
    packet owner,policy;
    int unsigned part;
    bit [N-1:0] check_bits,wait_bits;
    bit [N-1:0] edge_bits,armed,qualified;
    logic [N-1:0] prior;
    bit per_pin,latch_wait;
    int unsigned required[N],held[N];
    logic [N-1:0] wait_value;
    int unsigned needed;
    logic [N-1:0] expected;
    bit [N-1:0] pins;
    logic [N-1:0] levels,drive;
    longint unsigned due,finish;
    bit active;
  } pad_job_t;

  localparam int PAD_WORDS=(N-1)/32+1;
  function automatic bit has_phases(input packet r);
    return r.phase_wait_edges.size() || r.phase_wait_latch.size() || r.phase_pin_stable.size() ||
           r.phase_stable.size() || r.phase_wait_mask.size() ||
           r.phase_wait_value.size() || r.phase_ticks.size() || r.phase_mask.size() || r.phase_data.size() ||
           r.phase_check.size() || r.phase_expect.size();
  endfunction

  // Snapshot every step before reserving the union of drives and checks.
  function automatic bit prepare_phases(input packet r,ref pad_job_t job);
    longint unsigned words;
    words=64'(r.phase_ticks.size())*PAD_WORDS;
    if(!words || r.phase_mask.size()!=words || r.phase_data.size()!=words ||
       (r.phase_check.size() && r.phase_check.size()!=words) ||
       r.phase_expect.size()!=r.phase_check.size() ||
       (r.phase_wait_edges.size() && r.phase_wait_edges.size()!=words) ||
       (r.phase_wait_latch.size() && r.phase_wait_latch.size()!=r.phase_ticks.size()) ||
       (r.phase_pin_stable.size() && r.phase_pin_stable.size()!=64'(r.phase_ticks.size())*N)) return 0;
    if(r.phase_stable.size() || r.phase_wait_mask.size() || r.phase_wait_value.size() ||
       r.phase_wait_edges.size() || r.phase_wait_latch.size() || r.phase_pin_stable.size()) begin
      if(r.phase_stable.size()!=r.phase_ticks.size() ||
         r.phase_wait_mask.size()!=words || r.phase_wait_value.size()!=words) return 0;
      foreach(r.phase_stable[i]) begin
        bit selected;
        selected=0;
        if(r.phase_stable[i]>r.phase_ticks[i]) return 0;
        for(int k=0;k<N;k++) begin
          logic mask_bit;
          mask_bit=r.phase_wait_mask[i*PAD_WORDS+k/32][k%32];
          if($isunknown(mask_bit)) return 0;
          if(r.phase_wait_edges.size()) begin
            logic edge_bit;
            edge_bit=r.phase_wait_edges[i*PAD_WORDS+k/32][k%32];
            if($isunknown(edge_bit) || (edge_bit && (!mask_bit ||
               $isunknown(r.phase_wait_value[i*PAD_WORDS+k/32][k%32])))) return 0;
          end
          if(r.phase_pin_stable.size()) begin
            int unsigned limit;
            limit=r.phase_pin_stable[i*N+k];
            if($isunknown(limit) || limit>r.phase_ticks[i] || (limit && !mask_bit)) return 0;
          end
          selected|=mask_bit;
        end
        if(selected!=(r.phase_stable[i]!=0)) return 0;
      end
    end
    foreach(r.phase_ticks[i]) if(!r.phase_ticks[i]) return 0;
    job.pins='0;
    foreach(r.phase_mask[i]) begin
      int base;
      base=(i%PAD_WORDS)*32;
      for(int j=0;j<32 && base+j<N;j++) begin
        if($isunknown(r.phase_mask[i][j])) return 0;
        job.pins[base+j]|=r.phase_mask[i][j];
        if(r.phase_wait_mask.size()) job.pins[base+j]|=r.phase_wait_mask[i][j];
        if(r.phase_check.size()) begin
          if($isunknown(r.phase_check[i][j])) return 0;
          job.pins[base+j]|=r.phase_check[i][j];
        end
      end
    end
    job.policy=new r;
    return 1;
  endfunction

  function automatic void begin_phase(ref pad_job_t job,input longint unsigned cycle_no);
    packet r,q;
    int base;
    logic [N-1:0] enables;
    q=job.owner; r=job.policy;
    base=job.part*PAD_WORDS;
    job.wait_bits='0; job.wait_value='0; job.edge_bits='0;
    job.qualified='0; job.armed='1; job.prior=pads;
    job.per_pin=r.phase_pin_stable.size() || r.phase_wait_edges.size() || r.phase_wait_latch.size();
    job.latch_wait=r.phase_wait_latch.size() && r.phase_wait_latch[job.part];
    job.needed=r.phase_stable.size()?r.phase_stable[job.part]:0;
    q.phase_elapsed.push_back(0); q.phase_streak.push_back(0);
    enables='0; job.levels='0; job.check_bits='0; job.expected='0;
    for(int k=0;k<N;k++) begin
      int w;
      w=base+k/32;
      enables[k]=r.phase_mask[w][k%32];
      if(job.needed) begin
        job.wait_bits[k]=r.phase_wait_mask[w][k%32];
        job.wait_value[k]=r.phase_wait_value[w][k%32];
        job.held[k]=0; job.required[k]=job.needed;
        if(r.phase_pin_stable.size() && r.phase_pin_stable[job.part*N+k])
          job.required[k]=r.phase_pin_stable[job.part*N+k];
        if(r.phase_wait_edges.size() && r.phase_wait_edges[w][k%32]) begin
          job.edge_bits[k]=1; job.armed[k]=0;
        end
      end
      job.levels[k]=r.phase_data[w][k%32];
      if(r.phase_check.size()) begin
        job.check_bits[k]=r.phase_check[w][k%32];
        job.expected[k]=r.phase_expect[w][k%32];
      end
    end
    job.drive=enables & ~(open_drain & job.levels);
    job.finish=cycle_no+r.phase_ticks[job.part];
    q.phase_start.push_back(cycle_no);
    for(int k=0;k<PAD_WORDS;k++) begin
      q.phase_mismatch.push_back(0); q.phase_wait_diff.push_back(0);
      q.phase_enabled.push_back(job.drive>>(32*k));
      q.enabled[k]|=job.drive>>(32*k);
    end
  endfunction

  function automatic bit phase_ready(input pad_job_t job);
    if(!job.needed) return 0;
    if(job.per_pin) return (job.qualified & job.wait_bits)==job.wait_bits;
    return job.owner.phase_streak[job.part]>=job.needed;
  endfunction

  function automatic void sample_job(ref pad_job_t job);
        packet q;
        bit matched;
        matched=1;
        q=job.owner;
        if(job.policy!=null) q.phase_elapsed[job.part]++;
        for(int k=0;k<N;k++) begin
          if(job.policy!=null && job.wait_bits[k]) begin
            bit diff;
            diff=pads[k]!==job.wait_value[k];
            if(job.edge_bits[k]) begin
              if(diff) job.armed[k]=0;
              else if(job.prior[k]===~job.wait_value[k]) job.armed[k]=1;
            end
            job.prior[k]=pads[k];
            diff|=!job.armed[k];
            if(diff) matched=0;
            if(job.per_pin) begin
              if(diff) job.held[k]=0;
              else if(job.held[k]<job.required[k]) job.held[k]++;
              if(!job.latch_wait || job.held[k]>=job.required[k])
                job.qualified[k]=job.held[k]>=job.required[k];
              diff=!job.qualified[k];
            end
            q.phase_wait_diff[job.part*PAD_WORDS+k/32][k%32]=diff;
          end
          if((job.drive[k]===1 &&
              ($isunknown(pads[k]) || pads[k]!==job.levels[k])) ||
             (job.check_bits[k] && pads[k]!==job.expected[k])) begin
            q.mismatch[k/32][k%32]=1;
            if(job.policy!=null)
              q.phase_mismatch[job.part*PAD_WORDS+k/32][k%32]=1;
          end
        end
        if(job.policy!=null && job.needed) begin
          if(matched) q.phase_streak[job.part]++;
          else q.phase_streak[job.part]=0;
        end
  endfunction

  task automatic serial_phases(input packet q,r);
    pad_job_t job;
    longint unsigned cursor;
    if(!prepare_phases(r,job)) begin
      invalid_phases++; report_event(q,packet::INVALID_PHASE); return;
    end
    job.owner=q;
    q.answer_cycle=continuous_capture?sample_cycle:0;
    for(int k=0;k<PAD_WORDS;k++) begin
      q.reserved.push_back(job.pins>>(32*k));
      q.enabled.push_back(0); q.mismatch.push_back(0);
    end
    repeat(r.delay_cycles) @(posedge clk);
    @(negedge clk);
    cursor=continuous_capture?sample_cycle:r.delay_cycles;
    q.start_cycle=cursor;
    for(int i=0;i<job.policy.phase_ticks.size();i++) begin
      job.part=i; begin_phase(job,cursor);
      {oe,value}={job.drive,job.levels};
      repeat(job.policy.phase_ticks[i]) begin
        @(posedge clk);
        if(rst_n!==1) begin oe=0; return; end
        sample_job(job);
        if(phase_ready(job)) break;
      end
      @(negedge clk);
      cursor+=q.phase_elapsed[i];
      if(job.needed && !phase_ready(job)) begin
        oe=0; q.end_cycle=cursor; phase_timeouts++;
        report_event(q,packet::PHASE_TIMEOUT); return;
      end
    end
    oe=0; q.end_cycle=cursor; served_events++; report_event(q,packet::DRIVEN);
  endtask

  task automatic schedule_events();
    pad_job_t jobs[longint unsigned];
    forever begin
      bit [N-1:0] busy,waiting;
      logic [N-1:0] next_oe,next_value;
      int unsigned active_count;
      int i;
      @(negedge clk);
      if(rst_n!==1) return;
      busy=0; waiting=0; next_oe=0; next_value=0; active_count=0;
      // Retire all completed pulses first, including younger pulses.
      for(i=backlog.size()-1;i>=0;i--) begin
        packet q;
        longint unsigned key;
        q=backlog[i]; key=q.ticket;
        if(!jobs.exists(key) || !jobs[key].active) continue;
        if(jobs[key].policy!=null && jobs[key].needed) begin
          if(phase_ready(jobs[key])) jobs[key].finish=sample_cycle;
          else if(sample_cycle>=jobs[key].finish) begin
            q.end_cycle=sample_cycle; phase_timeouts++;
            report_event(q,packet::PHASE_TIMEOUT);
            jobs.delete(key); backlog.delete(i); continue;
          end
        end
        if(sample_cycle>=jobs[key].finish && jobs[key].policy!=null) begin
          pad_job_t next_job;
          next_job=jobs[key];
          if(next_job.part+1<next_job.policy.phase_ticks.size()) begin
            next_job.part++;
            begin_phase(next_job,sample_cycle);
            jobs[key]=next_job;
          end
        end
        if(sample_cycle>=jobs[key].finish) begin
          q.end_cycle=sample_cycle;
          served_events++; report_event(q,packet::DRIVEN);
          jobs.delete(key); backlog.delete(i);
        end else begin
          busy|=jobs[key].pins;
          active_count++;
        end
      end
      i=0;
      while(i<backlog.size()) begin
        packet q,r;
        pad_job_t job;
        longint unsigned key;
        q=backlog[i]; key=q.ticket;
        if(!jobs.exists(key)) begin
          r=null;
          if(q.needs_reply) begin
            if(answers.exists(key)) begin
              r=answers[key]; answers.delete(key);
            end else if(reply_timeout && sample_cycle-q.sample_cycle>=reply_timeout) begin
              issued.delete(key); expired_tickets++;
              report_event(q,packet::EXPIRED); backlog.delete(i); continue;
            end else begin i++; continue; end
          end else if(!replies.try_get(r)) begin
            if(blocking_reply) begin i++; continue; end
            skipped_events++; report_event(q,packet::NO_POLICY); backlog.delete(i); continue;
          end
          if(r==null) begin
            skipped_events++; report_event(q,packet::NO_POLICY); backlog.delete(i); continue;
          end
          job.policy=null; job.part=0; job.check_bits=0; job.expected=0;
          if(has_phases(r)) begin
            if(!prepare_phases(r,job)) begin
              invalid_phases++; report_event(q,packet::INVALID_PHASE);
              backlog.delete(i); continue;
            end
            job.levels=0;
          end else begin
            logic [N-1:0] mask;
            mask=0; job.levels=0;
            for(int k=0;k<N;k+=32) begin
              mask|=N'(r.strobe(k/32))<<k;
              job.levels|=N'(r.word(k/32))<<k;
            end
            if($isunknown(mask)) begin
              invalid_masks++; report_event(q,packet::INVALID_MASK);
              backlog.delete(i); continue;
            end
            job.pins=mask;
          end
          job.drive=job.policy==null ? (job.pins & ~(open_drain & job.levels)) : 0;
          job.owner=q; job.active=0;
          job.due=sample_cycle+r.delay_cycles;
          job.finish=r.count?r.count:1;
          q.answer_cycle=sample_cycle;
          for(int k=0;k<N;k+=32) begin
            q.reserved.push_back(job.pins>>k);
            q.enabled.push_back(job.drive>>k);
            q.mismatch.push_back(0);
          end
          jobs[key]=job;
        end
        job=jobs[key];
        if(!job.active) begin
          if(job.due>sample_cycle || |(job.pins & (busy|waiting)) ||
             (max_active && active_count>=max_active)) begin
            if(job.due<=sample_cycle) q.blocked_cycles++;
            waiting|=job.pins;
            i++; continue;
          end
          job.active=1;
          if(job.policy!=null) begin_phase(job,sample_cycle);
          else job.finish+=sample_cycle;
          jobs[key]=job; q.start_cycle=sample_cycle;
          busy|=job.pins; active_count++;
        end
        next_oe|=job.drive;
        next_value|=job.levels & job.pins;
        i++;
      end
      if(active_count>peak_active) peak_active=active_count;
      {oe,value}={next_oe,next_value};
      @(posedge clk);
      if(rst_n!==1) return;
      // The producer may append at this edge. It never edits live jobs.
      foreach(jobs[key]) if(jobs[key].active) begin
        sample_job(jobs[key]);
      end
    end
  endtask
endinterface
