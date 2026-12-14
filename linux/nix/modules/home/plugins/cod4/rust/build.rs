use cxx_qt_build::{CxxQtBuilder, PluginType, QmlModule};

fn main() {
    CxxQtBuilder::new_qml_module(
        QmlModule::new("Cod4").version(1, 0).plugin_type(PluginType::Dynamic),
    )
    .qt_module("Qml")
    .qt_module("Network")
    .files(["src/querier.rs"])
    .build();

    let map = format!(
        "{}/plugin-exports.map",
        std::env::var("OUT_DIR").unwrap()
    );
    std::fs::write(
        &map,
        "{\nglobal:\n qt_plugin_instance;\n qt_plugin_query_metadata_v2;\n};\n",
    )
    .unwrap();
    println!("cargo::rustc-link-arg=-Wl,--version-script={map}");
}
