# Run using bin/ci

CI.run do
  step "Style: Ruby", "bin/standardrb"
  step "Tests: Rails", "bin/rails test"
end
