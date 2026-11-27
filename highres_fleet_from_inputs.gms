* Climate-Robust Pathways: the fleet a milestone starts with, read from the
* bounds the inputs set. highres.gms saves it to the gdx and stops.
* Existing capacity is its upper bound, or its lower bound where it has none.

$if NOT "%fleet_dd%" == "" $abort fleet_from_inputs cannot be combined with fix_fleet or fleet_floor

var_exist_pcap_z.L(z,g) = var_exist_pcap_z.LO(z,g);
var_exist_pcap_z.L(z,g)$(var_exist_pcap_z.UP(z,g) < inf) = var_exist_pcap_z.UP(z,g);
var_exist_vre_pcap_r.L(z,vre,r)$(vre_lim(vre,z,r)) = var_exist_vre_pcap_r.LO(z,vre,r);
var_exist_vre_pcap_r.L(z,vre,r)$(vre_lim(vre,z,r) and var_exist_vre_pcap_r.UP(z,vre,r) < inf)
    = var_exist_vre_pcap_r.UP(z,vre,r);

* Existing transmission is fixed in the inputs.
var_exist_trans_pcap.L(z,z_alias,trans)$(trans_links(z,z_alias,trans))
    = var_exist_trans_pcap.LO(z,z_alias,trans);

* Stop if existing VRE in a zone is not in its grid cells.
parameter vre_gap(z,vre);
vre_gap(z,vre)$(var_exist_pcap_z.UP(z,vre) < inf) =
    var_exist_pcap_z.UP(z,vre) - sum(r$(vre_lim(vre,z,r)), var_exist_vre_pcap_r.L(z,vre,r));
abort$(smax((z,vre), vre_gap(z,vre)) > 1e-3)
    "existing VRE in a zone that is not in any of its grid cells", vre_gap;

* Plants under construction are a lower bound on total
* capacity, so the first expansion builds them.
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
