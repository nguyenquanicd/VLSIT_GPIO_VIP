class gpio_seq extends uvm_sequence #(gpio_item);
  `uvm_object_utils(gpio_seq)
  gpio_item transaction;
  function new(string name="gpio_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=gpio_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
