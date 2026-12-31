require "test_helper"

# Uploaded images are resized with libvips, which has to be installed on the machine.
class ImageResizingTest < ActiveSupport::TestCase
  test "an uploaded image can be resized" do
    upload = ActiveStorage::Blob.create_and_upload!(
      io: file_fixture("photo.png").open, filename: "photo.png"
    )

    resized = upload.variant(resize_to_limit: [ 40, 40 ]).processed.image.blob
    resized.analyze

    assert_equal 40, resized.metadata[:width]
  end
end
