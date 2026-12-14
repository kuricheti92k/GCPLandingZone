output "projects" {
  description = "key => { project_id, project_number }."
  value = {
    for k, m in module.project : k => {
      project_id     = m.project_id
      project_number = m.project_number
    }
  }
}
