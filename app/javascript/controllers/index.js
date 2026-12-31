// Loads each controller from controllers/**/*_controller when a page first uses it,
// so visitors don't download the ones for the CMS.
import { application } from "controllers/application"
import { lazyLoadControllersFrom } from "@hotwired/stimulus-loading"
lazyLoadControllersFrom("controllers", application)
