Pod::Spec.new do |s|
  s.name = "QueueProbe"
  s.version = "0.0.1"
  s.summary = "queue probe"
  s.homepage = "https://example.invalid"
  s.license = "MIT"
  s.author = "x"
  s.platforms = { :ios => "15.1" }
  s.source = { :path => "." }
  s.source_files = "*.{h,m,mm}"
  s.dependency "React-Core"
end
