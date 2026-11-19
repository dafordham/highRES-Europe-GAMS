* Climate-Robust Pathways: a milestone's starting fleet. highres.gms
* includes this file when fleet_from_inputs=ON and stops right after it.

* fleet_from_inputs=ON works out the fleet a milestone starts with,
* before anything is built. It reads each capacity from the bounds the inputs
* set, saves the fleet to the gdx and stops without solving.
* Existing capacity is the upper bound (for an FX input, that is its
* value). This keeps every plant the inputs haven't retired. A grid cell with
* no existing VRE has no upper bound, so it takes the lower bound, which is 0.
* [cl] New capacity is 0. Plants that start after the baseline year and by
* this milestone are a lower bound on total capacity in the inputs (their
* "mandate"), not existing capacity, so the starting fleet leaves them out.
* The dispatch lifts that bound (highres_fix_fleet.gms) and the expansion
* keeps it, so the first expansion builds them.

$if NOT "%fleet_dd%" == "" $abort fleet_from_inputs reads the fleet from the inputs, so it cannot be combined with fix_fleet or fleet_floor

var_exist_pcap_z.L(z,g) = var_exist_pcap_z.LO(z,g);
var_exist_pcap_z.L(z,g)$(var_exist_pcap_z.UP(z,g) < inf) = var_exist_pcap_z.UP(z,g);
var_exist_vre_pcap_r.L(z,vre,r)$(vre_lim(vre,z,r)) = var_exist_vre_pcap_r.LO(z,vre,r);
var_exist_vre_pcap_r.L(z,vre,r)$(vre_lim(vre,z,r) and var_exist_vre_pcap_r.UP(z,vre,r) < inf)
    = var_exist_vre_pcap_r.UP(z,vre,r);

* Existing transmission is always fixed in the inputs, so both bounds are the same.
var_exist_trans_pcap.L(z,z_alias,trans)$(trans_links(z,z_alias,trans))
    = var_exist_trans_pcap.LO(z,z_alias,trans);

* Stop if existing VRE in a zone isn't in any of its grid cells.
* vre_gap is how much is missing per zone (GW)
parameter vre_gap(z,vre);
vre_gap(z,vre)$(var_exist_pcap_z.UP(z,vre) < inf) =
    var_exist_pcap_z.UP(z,vre) - sum(r$(vre_lim(vre,z,r)), var_exist_vre_pcap_r.L(z,vre,r));
abort$(smax((z,vre), vre_gap(z,vre)) > 1e-3)
    "existing VRE in a zone that is not in any of its grid cells", vre_gap;

var_new_pcap_z.L(z,g) = 0.;
var_new_vre_pcap_r.L(z,vre,r) = 0.;
var_new_trans_pcap.L(z,z_alias,trans) = 0.;

$ifThen.fromstore "%storage%" == ON
var_exist_store_pcap_z.L(z,s) = var_exist_store_pcap_z.LO(z,s);
var_exist_store_pcap_z.L(z,s)$(var_exist_store_pcap_z.UP(z,s) < inf) = var_exist_store_pcap_z.UP(z,s);
var_exist_store_ecap_z.L(z,s) = var_exist_store_ecap_z.LO(z,s);
var_exist_store_ecap_z.L(z,s)$(var_exist_store_ecap_z.UP(z,s) < inf) = var_exist_store_ecap_z.UP(z,s);
var_new_store_pcap_z.L(z,s) = 0.;
var_new_store_ecap_z.L(z,s) = 0.;
$endIf.fromstore

$ifThen.fromhydro "%hydrores%" == ON
var_exist_hydro_ecap_z.L(z,hydro_res) = var_exist_hydro_ecap_z.LO(z,hydro_res);
var_exist_hydro_ecap_z.L(z,hydro_res)$(var_exist_hydro_ecap_z.UP(z,hydro_res) < inf)
    = var_exist_hydro_ecap_z.UP(z,hydro_res);
var_new_hydro_ecap_z.L(z,hydro_res) = 0.;
$endIf.fromhydro

execute_unload "%outname%.gdx"
    var_exist_pcap_z, var_new_pcap_z, var_tot_pcap_z,
    var_exist_vre_pcap_r, var_new_vre_pcap_r,
    var_exist_trans_pcap, var_new_trans_pcap
$IF "%storage%" == ON     , var_exist_store_pcap_z, var_new_store_pcap_z, var_exist_store_ecap_z, var_new_store_ecap_z
$IF "%hydrores%" == ON    , var_exist_hydro_ecap_z, var_new_hydro_ecap_z
;
