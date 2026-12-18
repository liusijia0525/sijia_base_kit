require_relative '../tool/apple_build_utils'

AppleBuildUtils.new(__dir__).run(*ARGV) if $PROGRAM_NAME == __FILE__
