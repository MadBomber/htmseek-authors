# frozen_string_literal: true

# What is above HTM's limit of ids is tried with a smaller limit: a made-up set does not need more than 1,000 documents
module SmallKept
  def with_kept(limit)
    real = Htmseek::ResultSet::KEPT
    set_kept(limit)
    yield
  ensure
    set_kept(real)
  end

  private

  def set_kept(limit)
    Htmseek::ResultSet.send(:remove_const, :KEPT)
    Htmseek::ResultSet.const_set(:KEPT, limit)
  end
end
