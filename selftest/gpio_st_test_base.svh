class gpio_st_test_base;
  static function void check_defaults();
    gpio_item item=new();
    if (!gpio_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
