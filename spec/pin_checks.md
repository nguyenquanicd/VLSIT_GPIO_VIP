# Pin checker inventory

The [requirements table](requirements.csv) lists the concurrent assertions and cover properties in the [base checker](../hdl/gpio_checker.sv). Each row includes the property label, expression and disable condition. The first two columns retain the original baseline IDs and kinds. Status records runtime execution only. All entries remain NOT_RUN.

Enable the additional checks before releasing reset by setting the checker instance's strict_pins bit to one. For a base interface instance named bus use the following in the surrounding testbench.

~~~systemverilog
initial bus.u_checker.strict_pins = 1'b1;
~~~

Leave the bit clear for the original configuration and intentional fault injection. All properties sample on the rising reference clock. A trigger cover counts opportunities for a conditional check. It cannot establish successful completion of the consequent. These properties apply to the base interface instance. Compile-time alternatives and wide interfaces need their own signal mappings.

Use a direct resolved feedback connection. Enabled pads must read back their requested value on the sampling edge. Do not enable for intentional contention or unsettled pad models.

| Additional assertion | Trigger | Required result |
|---|---|---|
| a_gpio_drive | `(\|oe)` | Same sample `(!$isunknown(out_data & oe))` |
| a_gpio_resolved | `(\|oe)` | Same sample `(!$isunknown(pin_in & oe) && ((pin_in ^ out_data) & oe)==0)` |
