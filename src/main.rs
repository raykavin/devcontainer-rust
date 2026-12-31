fn main() {
    let name = std::env::args().nth(1);
    println!("{}", my_app::hello(name.as_deref().unwrap_or("World")));
}
