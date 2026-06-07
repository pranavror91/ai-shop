user = User.create!(name: "Rahul", email: "rahul@test.com")

5.times do |i|
  user.orders.create!(total: (i+1)*100, status: "completed")
  user.payments.create!(amount: (i+1)*50, status: "paid")
end