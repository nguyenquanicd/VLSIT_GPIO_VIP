// Expected constructor values only. No DUT behavior.
class gpio_counterpart;
  static function bit matches(input gpio_item item);
    return {item.data, item.mask, item.cycles} === 72'd2199023255296;
  endfunction
endclass
