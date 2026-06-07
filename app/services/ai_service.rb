# app/services/ai_service.rb
class AiService
  def initialize(user, query)
    @user = user
    @query = query
  end

  def call
    ai_response = call_ai

    if ai_response["tool_calls"]
      tool_result = handle_tool(ai_response["tool_calls"].first)

      # 🔥 NEW STEP → send result back to AI
      final_response = call_ai_with_tool_result(tool_result)

      final_response
    else
      ai_response["text"]
    end
  end

  private

  def call_ai
     ##########The call_ai response determines whether a tool should be called. If required, it returns a structured tool_calls object containing the function name and arguments, which the backend uses to execute the corresponding logic ##########

    # response = HTTParty.post(
    #   "https://api.openai.com/v1/chat/.....ssss.dd",
    #   headers: {
    #     "Authorization" => "Bearer #{ENV['OPENAI_API_KEY']}",
    #     "Content-Type" => "application/json"
    #   },
    #   body: {
    #     model: "gpt-4o-mini",
    #     messages: [       #here, telling AI what user wants!!
    #       { role: "user", content: @query }   
    #     ],
    #     tools: tools_definition       #AI only guessued so ai SUGGESTS tool call so that real db data can be fetched. "I have a tool called get_orders Let me use it"
    #   }.to_json
    # )

   if @query.include?("orders")
    {
      "tool_calls" => [
        {
          "function" => {
            "name" => "get_orders",
            "arguments" => { "limit" => 2 }.to_json
          }
        }
      ]
    }
   else
    { "text" => "I can help with your data." }
   end

    # parse_response(response)
  end


  def tools_definition
    [
      {
        type: "function",
        function: {
          name: "get_orders",                 #mandetory
          description: "Fetch user orders",   #mandetory
          parameters: {                       #mandetory
            type: "object",
            properties: {
              limit: { type: "integer" }
            }
          }
        }
      },
      {
        type: "function",
        function: {
          name: "get_payments",
          description: "Fetch user payments",
          parameters: {
            type: "object",
            properties: {}
          }
        }
      }
    ]
  end


  def handle_tool(tool_call)
    name = tool_call["function"]["name"]
    args = JSON.parse(tool_call["function"]["arguments"])

    case name
    when "get_orders"
      orders = @user.orders.limit(args["limit"] || 3)
      format_orders(orders)

    when "get_payments"
      payments = @user.payments.limit(3)
      format_payments(payments)

    else
      "Unknown tool"
    end
  end

  def format_orders(orders)
    orders.map { |o| "Order ##{o.id} - ₹#{o.total}" }.join(", ")
  end

  def format_payments(payments)
    payments.map { |p| "Payment ##{p.id} - ₹#{p.amount}" }.join(", ")
  end

  def parse_response(response)
    body = JSON.parse(response.body)
    byebug
    message = body["choices"][0]["message"]

    {
      "tool_calls" => message["tool_calls"],   #message-tool_calls return karta hai tool function name, jisse hum specific rails model ka data nikal paye 
      "text" => message["content"]
    }
  end

   def call_ai_with_tool_result(tool_result)
     response = HTTParty.post(
       "https://api.openai.com/v1/chat/completions",
       headers: {
         "Authorization" => "Bearer #{ENV['OPENAI_API_KEY_DUMMY']}",
         "Content-Type" => "application/json"
       },
       body: {
         model: "gpt-4o-mini",
         messages: [
           { role: "user", content: @query },

           # 👇 Tell AI what tool returned
           {
             role: "tool",
             content: tool_result
           }
         ]
       }.to_json
     )

     body = JSON.parse(response.body)
     body["choices"][0]["message"]["content"]
   end
end