#!/usr/bin/env ruby
# Script to generate API keys for testing

puts "Generating API keys for workers..."
puts "=" * 50

Worker.all.each do |worker|
  api_key = worker.generate_api_key
  puts "Worker: #{worker.name}"
  puts "  ID: #{worker.id}"
  puts "  Role: #{worker.role}"
  puts "  API Key: #{api_key}"
  puts "  Organization ID: #{worker.organization_id}"
  puts "-" * 30
end

# Save test keys to file for easy reference
test_credentials = {}
Worker.all.each do |worker|
  api_key = worker.generate_api_key
  test_credentials[worker.id.to_s] = {
    name: worker.name,
    role: worker.role,
    api_key: api_key
  }
end

File.write('test_credentials.json', JSON.pretty_generate(test_credentials))
puts "\nTest credentials saved to test_credentials.json"