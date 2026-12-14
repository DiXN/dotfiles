pub mod querier;

use std::ffi::c_void;

unsafe extern "C" {
    fn qt_plugin_instance() -> *mut c_void;
}

#[used]
static PLUGIN_ANCHOR: unsafe extern "C" fn() -> *mut c_void = qt_plugin_instance;
