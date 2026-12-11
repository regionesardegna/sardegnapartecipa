Rails.application.config.to_prepare do
  
  Decidim.icons.register(
    name: "layout-grid-line", 
    icon: "layout-grid-line", 
    category: "system", 
    description: "", 
    engine: :core) 
  Decidim.icons.register(
    name: "spid-fill", 
    icon: "spid-fill", 
    category: "system", 
    description: "Icona per login SPID", 
    engine: :core)
  Decidim.icons.register(
    name: "book", 
    icon: "book", 
    category: "system", 
    description: "", 
    engine: :core)
  Decidim.icons.register(
    name: "data-transfer-download", 
    icon: "data-transfer-download", 
    category: "system", 
    description: "", 
  engine: :core)
  Decidim.icons.register(
    name: "survey-line", 
	icon: "survey-line", 
	category: "system", 
	description: "", 
    engine: :core)
  Decidim.icons.register(
    name: "book-open-line",
    icon: "book-open-line",
	category: "system",
	description: "",
    engine: :core)
  Decidim.icons.register(
    name: "arrow-down", 
    icon: "arrow-down", 
    category: "system", 
    description: "", 
    engine: :core)
  Decidim.icons.register(name: "bank-line", 
    icon: "bank-line", 
	category: "system", 
	description: "", 
	engine: :core)
  Decidim.icons.register(name: "ri-search-line", 
    icon: "ri-search-line", 
	category: "system", 
	description: "", 
    engine: :core)
  Decidim.icons.register(name: "ri-question-line", 
    icon: "ri-question-line", 
	category: "system", 
	description: "", 
    engine: :core)
end