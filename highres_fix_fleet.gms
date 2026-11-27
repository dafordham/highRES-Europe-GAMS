* Climate-Robust Pathways: the fleet from a .dd written by caps2dd.py.
* Existing capacity is fixed. fix_fleet also fixes new capacity, for a
* dispatch. fleet_floor floors it, for an expansion, so it can only grow.
* VRE is fixed per grid cell.

$ifThen.bothfleet NOT "%fix_fleet%" == ""
$if NOT "%fleet_floor%" == "" $abort fix_fleet (dispatch) and fleet_floor (expansion) cannot both be set
$endIf.bothfleet

* caps2dd.py writes every parameter, even empty ones, so a name that doesn't
* match the .dd stops GAMS.

parameters
par_fix_new_pcap_z(z,g)            fixed new non-VRE capacity by zone
par_fix_exist_pcap_z(z,g)          fixed existing non-VRE capacity by zone
par_fix_new_vre_pcap_r(z,vre,r)    fixed new VRE capacity by grid cell
par_fix_exist_vre_pcap_r(z,vre,r)  fixed existing VRE capacity by grid cell
$IF "%storage%" == ON par_fix_new_store_pcap_z(z,s)
$IF "%storage%" == ON par_fix_exist_store_pcap_z(z,s)
$IF "%storage%" == ON par_fix_new_store_ecap_z(z,s)
$IF "%storage%" == ON par_fix_exist_store_ecap_z(z,s)
$IF "%hydrores%" == ON par_fix_new_hydro_ecap_z(z,hydro_res)
$IF "%hydrores%" == ON par_fix_exist_hydro_ecap_z(z,hydro_res)
par_fix_new_trans_pcap(z,z_alias,trans)
par_fix_exist_trans_pcap(z,z_alias,trans)
;

$INCLUDE %datafolderpath%/%fleet_dd%.dd
;

* Zonal VRE is free, the cells are fixed below.

var_exist_pcap_z.LO(z,vre) = 0.;
var_exist_pcap_z.UP(z,vre) = inf;
var_new_pcap_z.LO(z,vre)   = 0.;
var_new_pcap_z.UP(z,vre)   = inf;

* Existing capacity is fixed in both modes.

var_exist_pcap_z.FX(z,g)$(not vre(g)) = par_fix_exist_pcap_z(z,g);
var_exist_vre_pcap_r.FX(z,vre,r)$(vre_lim(vre,z,r)) = par_fix_exist_vre_pcap_r(z,vre,r);
$IF "%storage%" == ON var_exist_store_pcap_z.FX(z,s) = par_fix_exist_store_pcap_z(z,s);
$IF "%storage%" == ON var_exist_store_ecap_z.FX(z,s) = par_fix_exist_store_ecap_z(z,s);
$IF "%hydrores%" == ON var_exist_hydro_ecap_z.FX(z,hydro_res) = par_fix_exist_hydro_ecap_z(z,hydro_res);
var_exist_trans_pcap.FX(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = par_fix_exist_trans_pcap(z,z_alias,trans);

$ifThen.mode "%fleet_floor%" == ""

* Dispatch: new capacity is fixed at what was built.

var_new_pcap_z.FX(z,g)$(not vre(g)) = par_fix_new_pcap_z(z,g);
var_new_vre_pcap_r.FX(z,vre,r)$(vre_lim(vre,z,r)) = par_fix_new_vre_pcap_r(z,vre,r);
$IF "%storage%" == ON var_new_store_pcap_z.FX(z,s) = par_fix_new_store_pcap_z(z,s);
$IF "%storage%" == ON var_new_store_ecap_z.FX(z,s) = par_fix_new_store_ecap_z(z,s);
$IF "%hydrores%" == ON var_new_hydro_ecap_z.FX(z,hydro_res) = par_fix_new_hydro_ecap_z(z,hydro_res);
var_new_trans_pcap.FX(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = par_fix_new_trans_pcap(z,z_alias,trans);

* A dispatch builds nothing, so the build limits are lifted, and eq_area_max is
* left out in highres.gms. An expansion can end slightly over a limit, within
* CPLEX's tolerance, because fixing that value would make the dispatch infeasible.

var_tot_pcap_z.LO(z,g) = 0;
var_tot_pcap_z.UP(z,g) = inf;
$IF "%storage%" == ON var_tot_store_pcap_z.LO(z,s) = 0;
$IF "%storage%" == ON var_tot_store_pcap_z.UP(z,s) = inf;
$IF "%storage%" == ON var_tot_store_ecap_z.LO(z,s) = 0;
$IF "%storage%" == ON var_tot_store_ecap_z.UP(z,s) = inf;
$IF "%hydrores%" == ON var_tot_hydro_ecap_z.LO(z,hydro_res) = 0;
$IF "%hydrores%" == ON var_tot_hydro_ecap_z.UP(z,hydro_res) = inf;

$else.mode

* Expansion: new capacity can only grow. Its floor is what was built minus
* floor_tol. A solved value can be above its own upper bound by up to CPLEX's
* eprhs, and a floor right at it would make .LO > .UP, which GAMS refuses.

scalar floor_tol   same as CPLEX eprhs / 1e-6 /;

var_new_pcap_z.LO(z,g)$(not vre(g)) = max(0., par_fix_new_pcap_z(z,g) - floor_tol);
var_new_vre_pcap_r.LO(z,vre,r)$(vre_lim(vre,z,r)) = max(0., par_fix_new_vre_pcap_r(z,vre,r) - floor_tol);
$IF "%storage%" == ON var_new_store_pcap_z.LO(z,s) = max(0., par_fix_new_store_pcap_z(z,s) - floor_tol);
$IF "%storage%" == ON var_new_store_ecap_z.LO(z,s) = max(0., par_fix_new_store_ecap_z(z,s) - floor_tol);
$IF "%hydrores%" == ON var_new_hydro_ecap_z.LO(z,hydro_res) = max(0., par_fix_new_hydro_ecap_z(z,hydro_res) - floor_tol);
var_new_trans_pcap.LO(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = max(0., par_fix_new_trans_pcap(z,z_alias,trans) - floor_tol);

$endIf.mode
