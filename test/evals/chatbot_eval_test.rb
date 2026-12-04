require "test_helper"

class ChatbotEvalTest < ActiveSupport::TestCase
  EVAL_CASES = [
    {
      question: "Tell me about the jeans you have",
      expected_product: "Trousers", # closest product in our seed data
      description: "should recommend the nearest matching product"
    },
    {
      question: "I need something to sit on",
      expected_product: "Chair",
      description: "should find relevant furniture"
    },
    {
      question: "Do you sell laptops?",
      expected_product: nil, # we don't stock this
      description: "should say we don't carry that product"
    }
  ]

  setup do
    user = User.find_or_create_by!(email: "john@doe.me") do |u|
      u.password = "secret"
    end
    @chat = Chat.create!(user: user)
  end

  # EVAL_CASES.each do |eval_case|
  #   test eval_case[:description] do
  #     user_message = Message.create!(chat: @chat, role: :user, content: eval_case[:question])

  #     CreateChatAssistantMessageJob.perform_now(user_message)
  #     answer = @chat.messages.last

  #     if eval_case[:expected_product]
  #       assert_includes answer.content.downcase,
  #                       eval_case[:expected_product].downcase,
  #                       "Expected '#{eval_case[:expected_product]}' in answer"
  #     else
  #       assert_match(/don't have|do not carry|not available/i, answer.content)
  #     end
  #   end
  # end

  def grade_with_llm(user_question, ai_answer)
    response = RubyLLM.chat().ask <<~PROMPT
      You are evaluating a chatbot for an e-commerce store selling clothing and furniture.
      The chatbot should recommend specific products from the store,
      not give generic advice, and honestly say when a product is not available.
      User question: #{user_question}
      Chatbot answer: #{ai_answer}
      Did the chatbot do its job correctly?
      Reply in this exact JSON format:
      { "verdict": "PASS" or "FAIL", "reason": "one sentence explaining why" }
    PROMPT
    JSON.parse(response.content)
  end

  test "should handle out-of-stock questions" do
    user_message = Message.create!(chat: @chat, content: "Do you have flying cars?", role: "user")
    CreateChatAssistantMessageJob.perform_now(user_message)
    answer = @chat.messages.last
    result = grade_with_llm(user_message.content, answer.content)
    assert_equal "PASS", result["verdict"], result["reason"]
  end
end