# app/controllers/ai_controller.rb
class AiController < ApplicationController
  def query
    user = User.first   # simplify for now

    response = AiService.new(user, params[:query]).call

    render json: { response: response }
  end
end