# GPIO parameterized UVM integration

N selects the pad count. Each packet uses low-to-high 32-bit slices. Use data for values and mask for output enables. Clear unused high bits in the last slice. Delay and drive duration remain measured in reference cycles.

Import uvm_pkg. Set the exact same parameter tuple on the interface, virtual interface and responder. Call connect_peer during build. The existing unparameterized responder class retains its factory name and default dimensions. The typed wrapper exposes the same observed and response policy methods.

## Integration example

~~~systemverilog
typedef gpio_vip_pkg::gpio_typed_responder #(96) peer_t;
typedef virtual gpio_responder_if #(96) bus_t;
peer_t peer;
function void connect_peer(uvm_component env,bus_t bus);
  uvm_config_db #(bus_t)::set(env,"peer","vif",bus);
  peer=peer_t::type_id::create("peer",env);
endfunction
~~~

The example is a compilation reference. Runtime qualification is deferred.

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Edge handshakes

See [Qualify GPIO handshakes by fresh edges and independent stable intervals](edge_handshakes.md). Runtime qualification remains NOT_RUN.
